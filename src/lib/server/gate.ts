// A shared-password "speedbump", NOT real authentication.
import { env } from 'cloudflare:workers';

export const GATE_COOKIE = 'gate';
export const FALLBACK_PASSWORD = 'MakingDisciples';

/** Cookie value derived from the password, so changing the password logs everyone out. */
export async function gateToken(password: string): Promise<string> {
	const bytes = new TextEncoder().encode(`dwumc-stream-schedule:${password}`);
	const digest = await crypto.subtle.digest('SHA-256', bytes);
	return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, '0')).join('');
}

export function appPassword(): string {
	return env.APP_PASSWORD || FALLBACK_PASSWORD;
}

export const gateCookieOptions = {
	path: '/',
	httpOnly: true,
	sameSite: 'lax',
	maxAge: 60 * 60 * 24 * 365
} as const;
