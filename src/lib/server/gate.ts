// Shared-password "speedbumps", NOT real authentication.
import { error } from '@sveltejs/kit';
import { env } from 'cloudflare:workers';

export const GATE_COOKIE = 'gate';
/** Remembers which volunteer is using this browser (self-selected, not verified). */
export const VOLUNTEER_COOKIE = 'volunteer';

/** volunteer: pick yourself and manage only yourself. admin: manage everything. */
export type Role = 'volunteer' | 'admin';

const FALLBACK_PASSWORDS: Record<Role, string> = {
	volunteer: 'MakingDisciples',
	admin: 'MakingDisciples!@'
};

export function passwords(): Record<Role, string> {
	return {
		volunteer: env.VOLUNTEER_PASSWORD || FALLBACK_PASSWORDS.volunteer,
		admin: env.ADMIN_PASSWORD || FALLBACK_PASSWORDS.admin
	};
}

/** Cookie value derived from role and password, so changing a password logs that role out. */
export async function gateToken(role: Role, password: string): Promise<string> {
	const bytes = new TextEncoder().encode(`dwumc-stream-schedule:${role}:${password}`);
	const digest = await crypto.subtle.digest('SHA-256', bytes);
	return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, '0')).join('');
}

export async function roleFromToken(token: string | undefined): Promise<Role | null> {
	if (!token) return null;
	const pw = passwords();
	if (token === (await gateToken('admin', pw.admin))) return 'admin';
	if (token === (await gateToken('volunteer', pw.volunteer))) return 'volunteer';
	return null;
}

export function requireAdmin(locals: App.Locals) {
	if (locals.role !== 'admin') error(403, 'Only admins can do that.');
}

export const gateCookieOptions = {
	path: '/',
	httpOnly: true,
	sameSite: 'lax',
	maxAge: 60 * 60 * 24 * 365
} as const;
