import { fail, redirect } from '@sveltejs/kit';
import { eq } from 'drizzle-orm';
import { volunteers } from '#lib/server/db/index.ts';
import { createSession, getSessionUser, normalizeEmail, verifyPassword } from '#lib/server/auth.ts';
import type { Actions, PageServerLoad } from './$types';

/** Only allow redirects to local paths. */
function safeNext(next: string | null): string {
	return next && next.startsWith('/') && !next.startsWith('//') ? next : '/';
}

export const load: PageServerLoad = async ({ locals, cookies, url }) => {
	if (await getSessionUser(locals.db, cookies))
		redirect(303, safeNext(url.searchParams.get('next')));
};

export const actions: Actions = {
	default: async ({ request, cookies, url, locals }) => {
		const form = await request.formData();
		const email = normalizeEmail(String(form.get('email') ?? ''));
		const password = String(form.get('password') ?? '');

		const found = email
			? await locals.db.query.volunteers.findFirst({
					where: eq(volunteers.email, email),
					columns: { id: true, passwordHash: true }
				})
			: undefined;

		// Always run the hash, so a missing account takes as long as a wrong password.
		const ok = await verifyPassword(password, found?.passwordHash ?? null);
		if (!found || !ok) return fail(400, { email: email ?? '', incorrect: true });

		await createSession(locals.db, cookies, found.id);
		redirect(303, safeNext(url.searchParams.get('next')));
	}
};
