import { error, redirect } from '@sveltejs/kit';
import type { Handle } from '@sveltejs/kit/hooks';
import { env } from 'cloudflare:workers';
import { eq } from 'drizzle-orm';
import { getDb, volunteers } from '#lib/server/db/index.ts';
import { GATE_COOKIE, VOLUNTEER_COOKIE, roleFromToken } from '#lib/server/gate.ts';

/** Paths a volunteer-role user may open: home, logout, and their own page. */
function volunteerMayAccess(path: string, meId: number | undefined): boolean {
	return (
		path === '/' || path === '/logout' || (meId !== undefined && path === `/volunteers/${meId}`)
	);
}

export const handle: Handle = async ({ event, resolve }) => {
	const path = event.url.pathname;

	if (!env.DB) error(500, 'D1 binding "DB" is not configured');
	event.locals.db = getDb(env.DB);
	event.locals.me = null;
	event.locals.role = 'volunteer';

	// Calendar feeds are fetched by calendar apps without cookies; the URL token authorizes them.
	if (path === '/login' || path.startsWith('/calendar/')) return resolve(event);

	const role = await roleFromToken(event.cookies.get(GATE_COOKIE));
	if (!role) redirect(303, `/login?next=${encodeURIComponent(path + event.url.search)}`);
	event.locals.role = role;

	const meId = Number(event.cookies.get(VOLUNTEER_COOKIE));
	if (Number.isInteger(meId) && meId > 0) {
		const me = await event.locals.db.query.volunteers.findFirst({
			where: eq(volunteers.id, meId),
			columns: { id: true, name: true }
		});
		if (me) event.locals.me = me;
		else event.cookies.delete(VOLUNTEER_COOKIE, { path: '/' });
	}

	if (role === 'volunteer' && !volunteerMayAccess(path, event.locals.me?.id)) {
		redirect(303, '/');
	}

	return resolve(event);
};
