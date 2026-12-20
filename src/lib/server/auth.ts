// Email + password accounts: password hashing, sessions, and invite/reset links.
import { error, type Cookies } from '@sveltejs/kit';
import { and, eq, gt } from 'drizzle-orm';
import { sessions, volunteers, type DB } from './db/index.ts';

/** volunteer: manage only yourself. admin: manage everything. */
export type Role = 'volunteer' | 'admin';

export const SESSION_COOKIE = 'session';
export const MIN_PASSWORD_LENGTH = 10;

const DAY_MS = 24 * 60 * 60 * 1000;
const SESSION_DAYS = 30;
/** Renew a session's expiry once it has fewer than this many days left. */
const SESSION_RENEW_DAYS = 15;
const PASSWORD_LINK_DAYS = 7;
/** Cloudflare Workers rejects PBKDF2 above 100,000 iterations. */
const PBKDF2_ITERATIONS = 100_000;

// ---------- encoding helpers ----------

export function toHex(bytes: ArrayBuffer | Uint8Array): string {
	return Array.from(new Uint8Array(bytes), (b) => b.toString(16).padStart(2, '0')).join('');
}

function toBase64(bytes: Uint8Array): string {
	return btoa(String.fromCharCode(...bytes));
}

function fromBase64(value: string): Uint8Array<ArrayBuffer> {
	return Uint8Array.from(atob(value), (c) => c.charCodeAt(0));
}

/** 32 random bytes, base64url, for cookies and links. */
export function randomToken(): string {
	return toBase64(crypto.getRandomValues(new Uint8Array(32)))
		.replace(/\+/g, '-')
		.replace(/\//g, '_')
		.replace(/=+$/, '');
}

export async function sha256Hex(value: string): Promise<string> {
	return toHex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value)));
}

function constantTimeEqual(a: Uint8Array, b: Uint8Array): boolean {
	if (a.length !== b.length) return false;
	let diff = 0;
	for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
	return diff === 0;
}

export function normalizeEmail(value: string | null | undefined): string | null {
	const email = value?.trim().toLowerCase();
	return email ? email : null;
}

// ---------- passwords ----------

async function pbkdf2(
	password: string,
	salt: Uint8Array<ArrayBuffer>,
	iterations: number
): Promise<Uint8Array> {
	const key = await crypto.subtle.importKey(
		'raw',
		new TextEncoder().encode(password),
		'PBKDF2',
		false,
		['deriveBits']
	);
	const bits = await crypto.subtle.deriveBits(
		{ name: 'PBKDF2', hash: 'SHA-256', salt, iterations },
		key,
		256
	);
	return new Uint8Array(bits);
}

/** Returns "pbkdf2-sha256$<iterations>$<salt b64>$<hash b64>". */
export async function hashPassword(password: string): Promise<string> {
	const salt = crypto.getRandomValues(new Uint8Array(16));
	const hash = await pbkdf2(password, salt, PBKDF2_ITERATIONS);
	return `pbkdf2-sha256$${PBKDF2_ITERATIONS}$${toBase64(salt)}$${toBase64(hash)}`;
}

/** A well-formed hash of a random password, used to spend the same time on unknown emails. */
const DUMMY_HASH = `pbkdf2-sha256$${PBKDF2_ITERATIONS}$AAAAAAAAAAAAAAAAAAAAAA==$AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=`;

export async function verifyPassword(password: string, stored: string | null): Promise<boolean> {
	const [scheme, iterations, salt, hash] = (stored ?? DUMMY_HASH).split('$');
	if (scheme !== 'pbkdf2-sha256' || !iterations || !salt || !hash) return false;
	const actual = await pbkdf2(password, fromBase64(salt), Number(iterations));
	return constantTimeEqual(actual, fromBase64(hash)) && stored !== null;
}

/** An error message, or null when the pair is acceptable. */
export function checkNewPassword(password: string, confirm: string): string | null {
	if (password.length < MIN_PASSWORD_LENGTH) {
		return `Use at least ${MIN_PASSWORD_LENGTH} characters.`;
	}
	if (password !== confirm) return "The two passwords don't match.";
	return null;
}

// ---------- sessions ----------

function sessionCookieOptions(expiresAt: Date) {
	// SvelteKit sets `secure` automatically, except on http://localhost.
	return { path: '/', httpOnly: true, sameSite: 'lax', expires: expiresAt } as const;
}

export async function createSession(db: DB, cookies: Cookies, volunteerId: number): Promise<void> {
	const token = randomToken();
	const expiresAt = new Date(Date.now() + SESSION_DAYS * DAY_MS);
	await db.insert(sessions).values({
		idHash: await sha256Hex(token),
		volunteerId,
		expiresAt: expiresAt.toISOString()
	});
	cookies.set(SESSION_COOKIE, token, sessionCookieOptions(expiresAt));
}

export type SessionUser = { id: number; name: string; isAdmin: boolean };

/** The signed-in volunteer, or null. Extends the session when it is getting old. */
export async function getSessionUser(db: DB, cookies: Cookies): Promise<SessionUser | null> {
	const token = cookies.get(SESSION_COOKIE);
	if (!token) return null;
	const idHash = await sha256Hex(token);
	const now = new Date();
	const [row] = await db
		.select({
			id: volunteers.id,
			name: volunteers.name,
			isAdmin: volunteers.isAdmin,
			expiresAt: sessions.expiresAt
		})
		.from(sessions)
		.innerJoin(volunteers, eq(sessions.volunteerId, volunteers.id))
		.where(and(eq(sessions.idHash, idHash), gt(sessions.expiresAt, now.toISOString())))
		.limit(1);

	if (!row) {
		cookies.delete(SESSION_COOKIE, { path: '/' });
		return null;
	}

	if (new Date(row.expiresAt).getTime() - now.getTime() < SESSION_RENEW_DAYS * DAY_MS) {
		const expiresAt = new Date(now.getTime() + SESSION_DAYS * DAY_MS);
		await db
			.update(sessions)
			.set({ expiresAt: expiresAt.toISOString() })
			.where(eq(sessions.idHash, idHash));
		cookies.set(SESSION_COOKIE, token, sessionCookieOptions(expiresAt));
	}

	return { id: row.id, name: row.name, isAdmin: row.isAdmin };
}

export async function destroySession(db: DB, cookies: Cookies): Promise<void> {
	const token = cookies.get(SESSION_COOKIE);
	if (token) await db.delete(sessions).where(eq(sessions.idHash, await sha256Hex(token)));
	cookies.delete(SESSION_COOKIE, { path: '/' });
}

/** Sign a volunteer out everywhere (after a password change or reset). */
export async function destroyAllSessions(db: DB, volunteerId: number): Promise<void> {
	await db.delete(sessions).where(eq(sessions.volunteerId, volunteerId));
}

// ---------- invite / reset links ----------

/** Create a one-time link to set a password, replacing any earlier link. */
export async function issuePasswordLink(
	db: DB,
	volunteerId: number,
	origin: string
): Promise<{ link: string; expiresAt: string }> {
	const token = randomToken();
	const expiresAt = new Date(Date.now() + PASSWORD_LINK_DAYS * DAY_MS).toISOString();
	await db
		.update(volunteers)
		.set({ passwordTokenHash: await sha256Hex(token), passwordTokenExpiresAt: expiresAt })
		.where(eq(volunteers.id, volunteerId));
	return { link: `${origin}/set-password/${token}`, expiresAt };
}

/** The volunteer a still-valid link belongs to, or null. */
export async function findByPasswordToken(db: DB, token: string) {
	const found = await db.query.volunteers.findFirst({
		where: eq(volunteers.passwordTokenHash, await sha256Hex(token)),
		columns: { id: true, name: true, email: true, passwordTokenExpiresAt: true }
	});
	if (!found?.passwordTokenExpiresAt) return null;
	if (new Date(found.passwordTokenExpiresAt).getTime() <= Date.now()) return null;
	return found;
}

// ---------- authorization ----------

export function requireAdmin(locals: App.Locals) {
	if (locals.role !== 'admin') error(403, 'Only admins can do that.');
}
