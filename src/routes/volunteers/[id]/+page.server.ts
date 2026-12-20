import { error, fail, redirect } from '@sveltejs/kit';
import { asc, eq, gte } from 'drizzle-orm';
import { todayIso } from '#lib/format.ts';
import { assignments, availability, events, volunteers } from '#lib/server/db/index.ts';
import { optionalText, parseId, parseStatus, requiredText } from '#lib/server/forms.ts';
import { assign, setAvailability, unassign } from '#lib/server/scheduling.ts';
import { VOLUNTEER_COOKIE, requireAdmin } from '#lib/server/gate.ts';
import { ensureCalendarToken, resetCalendarToken } from '#lib/server/calendar.ts';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals, params, url }) => {
	const volunteerId = parseId(params.id);
	const [volunteer, upcoming, availabilityRows, assignmentRows] = await Promise.all([
		locals.db.query.volunteers.findFirst({ where: eq(volunteers.id, volunteerId) }),
		locals.db
			.select()
			.from(events)
			.where(gte(events.startsAt, todayIso()))
			.orderBy(asc(events.startsAt)),
		locals.db.select().from(availability).where(eq(availability.volunteerId, volunteerId)),
		locals.db.select().from(assignments).where(eq(assignments.volunteerId, volunteerId))
	]);
	if (!volunteer) error(404, 'Volunteer not found');

	const calendarToken = await ensureCalendarToken(locals.db, volunteer);

	const statusByEvent = new Map(availabilityRows.map((a) => [a.eventId, a.status]));
	const assigned = new Set(assignmentRows.map((a) => a.eventId));

	return {
		volunteer,
		calendarUrl: `${url.origin}/calendar/${calendarToken}.ics`,
		rows: upcoming.map((event) => ({
			event,
			status: statusByEvent.get(event.id) ?? null,
			assigned: assigned.has(event.id)
		}))
	};
};

export const actions: Actions = {
	// Allowed for volunteers: hooks only let them reach their own page.
	resetCalendar: async ({ locals, params }) => {
		await resetCalendarToken(locals.db, parseId(params.id));
		return { calendarReset: true };
	},
	update: async ({ request, locals, params }) => {
		requireAdmin(locals);
		const form = await request.formData();
		const name = requiredText(form, 'name');
		if (!name) return fail(400, { error: 'Name is required.' });
		await locals.db
			.update(volunteers)
			.set({
				name,
				email: optionalText(form, 'email'),
				phone: optionalText(form, 'phone'),
				notes: optionalText(form, 'notes')
			})
			.where(eq(volunteers.id, parseId(params.id)));
		return { saved: true };
	},
	delete: async ({ locals, params, cookies }) => {
		requireAdmin(locals);
		const id = parseId(params.id);
		await locals.db.delete(volunteers).where(eq(volunteers.id, id));
		if (locals.me?.id === id) cookies.delete(VOLUNTEER_COOKIE, { path: '/' });
		redirect(303, '/volunteers');
	},
	assign: async ({ request, locals, params }) => {
		requireAdmin(locals);
		const form = await request.formData();
		await assign(locals.db, parseId(params.id), parseId(form.get('eventId')));
	},
	unassign: async ({ request, locals, params }) => {
		requireAdmin(locals);
		const form = await request.formData();
		await unassign(locals.db, parseId(params.id), parseId(form.get('eventId')));
	},
	setAvailability: async ({ request, locals, params }) => {
		const form = await request.formData();
		await setAvailability(
			locals.db,
			parseId(params.id),
			parseId(form.get('eventId')),
			parseStatus(form)
		);
	}
};
