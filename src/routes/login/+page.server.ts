import { fail, redirect } from '@sveltejs/kit';
import { GATE_COOKIE, gateCookieOptions, gateToken, passwords } from '#lib/server/gate.ts';
import type { Actions } from './$types';

/** Only allow redirects to local paths. */
function safeNext(next: string | null): string {
	return next && next.startsWith('/') && !next.startsWith('//') ? next : '/';
}

export const actions: Actions = {
	default: async ({ request, cookies, url }) => {
		const form = await request.formData();
		const password = String(form.get('password') ?? '');
		const pw = passwords();
		const role = password === pw.admin ? 'admin' : password === pw.volunteer ? 'volunteer' : null;

		if (!role) return fail(400, { incorrect: true });

		cookies.set(GATE_COOKIE, await gateToken(role, pw[role]), gateCookieOptions);
		redirect(303, safeNext(url.searchParams.get('next')));
	}
};
