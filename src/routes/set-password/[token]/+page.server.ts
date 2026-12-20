import { fail, redirect } from '@sveltejs/kit';
import { eq } from 'drizzle-orm';
import { volunteers } from '#lib/server/db/index.ts';
import {
	checkNewPassword,
	createSession,
	destroyAllSessions,
	findByPasswordToken,
	hashPassword,
	MIN_PASSWORD_LENGTH
} from '#lib/server/auth.ts';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals, params }) => {
	const found = await findByPasswordToken(locals.db, params.token);
	return {
		valid: found !== null,
		name: found?.name ?? null,
		email: found?.email ?? null,
		minLength: MIN_PASSWORD_LENGTH
	};
};

export const actions: Actions = {
	default: async ({ request, locals, params, cookies }) => {
		const found = await findByPasswordToken(locals.db, params.token);
		if (!found) return fail(400, { error: 'This link has expired. Ask an admin for a new one.' });

		const form = await request.formData();
		const password = String(form.get('password') ?? '');
		const problem = checkNewPassword(password, String(form.get('confirm') ?? ''));
		if (problem) return fail(400, { error: problem });

		await locals.db
			.update(volunteers)
			.set({
				passwordHash: await hashPassword(password),
				passwordTokenHash: null,
				passwordTokenExpiresAt: null
			})
			.where(eq(volunteers.id, found.id));
		await destroyAllSessions(locals.db, found.id);
		await createSession(locals.db, cookies, found.id);
		redirect(303, '/');
	}
};
