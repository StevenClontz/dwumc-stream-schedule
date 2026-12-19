import { fail, redirect } from '@sveltejs/kit';
import { GATE_COOKIE, appPassword, gateCookieOptions, gateToken } from '#lib/server/gate.ts';
import type { Actions } from './$types';

/** Only allow redirects to local paths. */
function safeNext(next: string | null): string {
	return next && next.startsWith('/') && !next.startsWith('//') ? next : '/';
}

export const actions: Actions = {
	default: async ({ request, cookies, url }) => {
		const form = await request.formData();
		const password = String(form.get('password') ?? '');
		const expected = appPassword();

		if (password !== expected) {
			return fail(400, { incorrect: true });
		}

		cookies.set(GATE_COOKIE, await gateToken(expected), gateCookieOptions);
		redirect(303, safeNext(url.searchParams.get('next')));
	}
};
