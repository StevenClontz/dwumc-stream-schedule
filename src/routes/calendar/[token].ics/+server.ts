import { error } from '@sveltejs/kit';
import { eq } from 'drizzle-orm';
import { assignments, volunteers } from '#lib/server/db/index.ts';
import { CALENDAR_TOKEN_PATTERN } from '#lib/server/calendar.ts';
import { buildCalendar } from '#lib/server/ics.ts';
import type { RequestHandler } from './$types';

// Reached without the password cookie (see hooks.server.ts): the token is the credential.
export const GET: RequestHandler = async ({ params, locals, url }) => {
	if (!CALENDAR_TOKEN_PATTERN.test(params.token)) error(404, 'Not found');

	const volunteer = await locals.db.query.volunteers.findFirst({
		where: eq(volunteers.calendarToken, params.token),
		columns: { id: true, name: true }
	});
	if (!volunteer) error(404, 'Not found');

	const rows = await locals.db.query.assignments.findMany({
		where: eq(assignments.volunteerId, volunteer.id),
		with: {
			event: {
				with: { assignments: { with: { volunteer: { columns: { name: true } } } } }
			}
		}
	});

	const body = buildCalendar({
		name: volunteer.name,
		events: rows
			.map(({ event }) => ({
				id: event.id,
				title: event.title,
				startsAt: event.startsAt,
				notes: event.notes,
				servingNames: event.assignments.map((a) => a.volunteer.name).sort()
			}))
			.sort((a, b) => a.startsAt.localeCompare(b.startsAt))
	});

	const headers: Record<string, string> = {
		'content-type': 'text/calendar; charset=utf-8',
		'cache-control': 'private, max-age=300'
	};
	if (url.searchParams.has('download')) {
		const slug = volunteer.name
			.toLowerCase()
			.replace(/[^a-z0-9]+/g, '-')
			.replace(/^-|-$/g, '');
		headers['content-disposition'] =
			`attachment; filename="stream-schedule-${slug || 'calendar'}.ics"`;
	}
	return new Response(body, { headers });
};
