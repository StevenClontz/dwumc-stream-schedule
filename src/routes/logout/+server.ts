import { redirect } from '@sveltejs/kit';
import { GATE_COOKIE, VOLUNTEER_COOKIE } from '#lib/server/gate.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = ({ cookies }) => {
	cookies.delete(GATE_COOKIE, { path: '/' });
	cookies.delete(VOLUNTEER_COOKIE, { path: '/' });
	redirect(303, '/login');
};
