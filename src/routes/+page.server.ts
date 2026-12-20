import { error, fail, redirect } from '@sveltejs/kit';
import { asc, eq } from 'drizzle-orm';
import { volunteers } from '#lib/server/db/index.ts';
import { parseId } from '#lib/server/forms.ts';
import { VOLUNTEER_COOKIE, gateCookieOptions } from '#lib/server/gate.ts';
import { createVolunteer } from '#lib/server/volunteers.ts';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals }) => {
	const all = await locals.db
		.select({ id: volunteers.id, name: volunteers.name })
		.from(volunteers)
		.orderBy(asc(volunteers.name));
	return { volunteers: all };
};

export const actions: Actions = {
	pick: async ({ request, locals, cookies }) => {
		const id = parseId((await request.formData()).get('volunteerId'));
		const found = await locals.db.query.volunteers.findFirst({
			where: eq(volunteers.id, id),
			columns: { id: true }
		});
		if (!found) error(404, 'Volunteer not found');
		cookies.set(VOLUNTEER_COOKIE, String(id), gateCookieOptions);
		redirect(303, `/volunteers/${id}`);
	},
	create: async ({ request, locals, cookies }) => {
		const result = await createVolunteer(locals.db, await request.formData());
		if ('error' in result) return fail(400, result);
		cookies.set(VOLUNTEER_COOKIE, String(result.id), gateCookieOptions);
		redirect(303, `/volunteers/${result.id}`);
	}
};
