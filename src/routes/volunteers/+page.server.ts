import { fail } from '@sveltejs/kit';
import { asc } from 'drizzle-orm';
import { volunteers } from '#lib/server/db/index.ts';
import { optionalText, requiredText } from '#lib/server/forms.ts';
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
		const form = await request.formData();
		const name = requiredText(form, 'name');
		if (!name) return fail(400, { error: 'Name is required.' });
		await locals.db.insert(volunteers).values({
			name,
			email: optionalText(form, 'email'),
			phone: optionalText(form, 'phone'),
			notes: optionalText(form, 'notes')
		});
		return { created: name };
	}
};
