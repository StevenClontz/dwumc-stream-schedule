import { redirect } from '@sveltejs/kit';
import { GATE_COOKIE } from '#lib/server/gate.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = ({ cookies }) => {
	cookies.delete(GATE_COOKIE, { path: '/' });
	redirect(303, '/login');
};
