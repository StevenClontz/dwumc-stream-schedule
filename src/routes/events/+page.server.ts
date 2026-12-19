import { fail, redirect } from '@sveltejs/kit';
import { asc } from 'drizzle-orm';
import { events } from '#lib/server/db/index.ts';
import { optionalText, requiredText } from '#lib/server/forms.ts';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals }) => {
	const all = await locals.db.query.events.findMany({
		orderBy: asc(events.startsAt),
		with: { assignments: { with: { volunteer: { columns: { id: true, name: true } } } } }
	});
	return { events: all };
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		const form = await request.formData();
		const title = requiredText(form, 'title');
		const startsAt = requiredText(form, 'startsAt');
		if (!title || !startsAt) {
			return fail(400, { error: 'Title and start time are required.' });
		}
		const [created] = await locals.db
			.insert(events)
			.values({ title, startsAt, notes: optionalText(form, 'notes') })
			.returning({ id: events.id });
		redirect(303, `/events/${created.id}`);
	}
};
