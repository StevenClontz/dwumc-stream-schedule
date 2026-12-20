import { fail } from '@sveltejs/kit';
import { asc } from 'drizzle-orm';
import { volunteers } from '#lib/server/db/index.ts';
import { createVolunteer } from '#lib/server/volunteers.ts';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals }) => {
	const all = await locals.db.query.volunteers.findMany({
		orderBy: asc(volunteers.name),
		columns: { id: true, name: true, email: true, isAdmin: true, passwordHash: true },
		with: { assignments: { columns: { eventId: true } } }
	});
	// Replace the hash with a flag before sending rows to the browser.
	return {
		volunteers: all.map(({ passwordHash, ...v }) => ({ ...v, hasAccount: passwordHash !== null }))
	};
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		const result = await createVolunteer(locals.db, await request.formData());
		if ('error' in result) return fail(400, result);
		return { created: result.name };
	}
};
