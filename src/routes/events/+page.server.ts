import { fail, redirect } from '@sveltejs/kit';
import { asc } from 'drizzle-orm';
import { events } from '#lib/server/db/index.ts';
import { optionalText, requiredText } from '#lib/server/forms.ts';
import { MAX_OCCURRENCES, weeklyOccurrences } from '#lib/recurrence.ts';
import type { Actions, PageServerLoad } from './$types';

/** Rows per INSERT: 3 bound params each keeps us under D1's 100-parameter limit. */
const CHUNK_SIZE = 25;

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
		const notes = optionalText(form, 'notes');

		const repeatUntil = form.get('repeat') === 'weekly' ? optionalText(form, 'repeatUntil') : null;
		if (!repeatUntil) {
			const [created] = await locals.db
				.insert(events)
				.values({ title, startsAt, notes })
				.returning({ id: events.id });
			redirect(303, `/events/${created.id}`);
		}

		const dates = weeklyOccurrences(startsAt, repeatUntil);
		if (!dates) return fail(400, { error: 'Invalid start time or end date.' });
		if (dates.length === 0) {
			return fail(400, { error: 'The end date must be on or after the first event.' });
		}
		if (dates.length > MAX_OCCURRENCES) {
			return fail(400, { error: `That would create more than ${MAX_OCCURRENCES} events.` });
		}

		// D1 limits bound parameters per statement (100), so insert in chunks within one batch.
		const rows = dates.map((date) => ({ title, startsAt: date, notes }));
		const chunks = [];
		for (let i = 0; i < rows.length; i += CHUNK_SIZE) {
			chunks.push(locals.db.insert(events).values(rows.slice(i, i + CHUNK_SIZE)));
		}
		await locals.db.batch(chunks as [(typeof chunks)[number], ...typeof chunks]);
		redirect(303, '/events');
	}
};
