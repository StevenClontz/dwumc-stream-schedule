import { error, redirect } from '@sveltejs/kit';
import type { Handle } from '@sveltejs/kit/hooks';
import { env } from 'cloudflare:workers';
import { getDb } from '#lib/server/db/index.ts';
import { GATE_COOKIE, appPassword, gateToken } from '#lib/server/gate.ts';

export const handle: Handle = async ({ event, resolve }) => {
	const path = event.url.pathname;

	if (path !== '/login') {
		const expected = await gateToken(appPassword());
		if (event.cookies.get(GATE_COOKIE) !== expected) {
			redirect(303, `/login?next=${encodeURIComponent(path + event.url.search)}`);
		}
	}

	if (!env.DB) error(500, 'D1 binding "DB" is not configured');
	event.locals.db = getDb(env.DB);

	return resolve(event);
};
