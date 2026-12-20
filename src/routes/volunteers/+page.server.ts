import { fail } from '@sveltejs/kit';
import { asc } from 'drizzle-orm';
import { volunteers } from '#lib/server/db/index.ts';
import { createVolunteer } from '#lib/server/volunteers.ts';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals }) => {
	const all = await locals.db.query.volunteers.findMany({
		orderBy: asc(volunteers.name),
		with: { assignments: { columns: { eventId: true } } }
	});
	return { volunteers: all };
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		const result = await createVolunteer(locals.db, await request.formData());
		if ('error' in result) return fail(400, result);
		return { created: result.name };
	}
};
