import { error, fail, redirect } from '@sveltejs/kit';
import { asc, eq } from 'drizzle-orm';
import { assignments, availability, events, volunteers } from '#lib/server/db/index.ts';
import { optionalText, parseId, parseStatus, requiredText } from '#lib/server/forms.ts';
import { assign, setAvailability, unassign } from '#lib/server/scheduling.ts';
import type { Actions, PageServerLoad } from './$types';

const statusOrder = { yes: 0, maybe: 1, unset: 2, no: 3 } as const;

export const load: PageServerLoad = async ({ locals, params }) => {
	const eventId = parseId(params.id);
	const [event, allVolunteers, availabilityRows, assignmentRows] = await Promise.all([
		locals.db.query.events.findFirst({ where: eq(events.id, eventId) }),
		locals.db
			.select({ id: volunteers.id, name: volunteers.name })
			.from(volunteers)
			.orderBy(asc(volunteers.name)),
		locals.db.select().from(availability).where(eq(availability.eventId, eventId)),
		locals.db.select().from(assignments).where(eq(assignments.eventId, eventId))
	]);
	if (!event) error(404, 'Event not found');

	const statusByVolunteer = new Map(availabilityRows.map((a) => [a.volunteerId, a.status]));
	const assigned = new Set(assignmentRows.map((a) => a.volunteerId));

	const rows = allVolunteers
		.map((volunteer) => ({
			volunteer,
			status: statusByVolunteer.get(volunteer.id) ?? null,
			assigned: assigned.has(volunteer.id)
		}))
		.sort(
			(a, b) =>
				Number(b.assigned) - Number(a.assigned) ||
				statusOrder[a.status ?? 'unset'] - statusOrder[b.status ?? 'unset'] ||
				a.volunteer.name.localeCompare(b.volunteer.name)
		);

	return { event, rows };
};

export const actions: Actions = {
	update: async ({ request, locals, params }) => {
		const form = await request.formData();
		const title = requiredText(form, 'title');
		const startsAt = requiredText(form, 'startsAt');
		if (!title || !startsAt) return fail(400, { error: 'Title and start time are required.' });
		await locals.db
			.update(events)
			.set({ title, startsAt, notes: optionalText(form, 'notes') })
			.where(eq(events.id, parseId(params.id)));
		return { saved: true };
	},
	delete: async ({ locals, params }) => {
		await locals.db.delete(events).where(eq(events.id, parseId(params.id)));
		redirect(303, '/events');
	},
	assign: async ({ request, locals, params }) => {
		const form = await request.formData();
		await assign(locals.db, parseId(form.get('volunteerId')), parseId(params.id));
	},
	unassign: async ({ request, locals, params }) => {
		const form = await request.formData();
		await unassign(locals.db, parseId(form.get('volunteerId')), parseId(params.id));
	},
	setAvailability: async ({ request, locals, params }) => {
		const form = await request.formData();
		await setAvailability(
			locals.db,
			parseId(form.get('volunteerId')),
			parseId(params.id),
			parseStatus(form)
		);
	}
};
