import { error, redirect } from '@sveltejs/kit';
import type { Handle } from '@sveltejs/kit/hooks';
import { env } from 'cloudflare:workers';
import { getDb } from '#lib/server/db/index.ts';
import { getSessionUser } from '#lib/server/auth.ts';

/** Paths a volunteer-role user may open: home, logout, and their own page. */
function volunteerMayAccess(path: string, meId: number): boolean {
	return path === '/' || path === '/logout' || path === `/volunteers/${meId}`;
}

/** Reachable without signing in. Calendar apps fetch feeds without cookies; the URL token authorizes them. */
function isPublic(path: string): boolean {
	return path === '/login' || path.startsWith('/set-password/') || path.startsWith('/calendar/');
}

export const handle: Handle = async ({ event, resolve }) => {
	const path = event.url.pathname;

	if (!env.DB) error(500, 'D1 binding "DB" is not configured');
	event.locals.db = getDb(env.DB);
	event.locals.me = null;
	event.locals.role = 'volunteer';

	if (isPublic(path)) return resolve(event);

	const user = await getSessionUser(event.locals.db, event.cookies);
	if (!user) redirect(303, `/login?next=${encodeURIComponent(path + event.url.search)}`);

	event.locals.me = { id: user.id, name: user.name };
	event.locals.role = user.isAdmin ? 'admin' : 'volunteer';

	if (!user.isAdmin && !volunteerMayAccess(path, user.id)) redirect(303, '/');

	return resolve(event);
};
