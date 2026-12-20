import { error, fail, redirect } from '@sveltejs/kit';
import { asc, eq, gte } from 'drizzle-orm';
import { todayIso } from '#lib/format.ts';
import { assignments, availability, events, volunteers } from '#lib/server/db/index.ts';
import { optionalText, parseId, parseStatus, requiredText } from '#lib/server/forms.ts';
import { assign, setAvailability, unassign } from '#lib/server/scheduling.ts';
import {
	checkNewPassword,
	createSession,
	destroyAllSessions,
	hashPassword,
	issuePasswordLink,
	MIN_PASSWORD_LENGTH,
	normalizeEmail,
	requireAdmin,
	verifyPassword
} from '#lib/server/auth.ts';
import { EMAIL_TAKEN, emailTaken } from '#lib/server/volunteers.ts';
import { ensureCalendarToken, resetCalendarToken } from '#lib/server/calendar.ts';
import type { PasswordLinkKind } from '#lib/emailText.ts';
import type { Actions, PageServerLoad } from './$types';

export type AccountStatus =
	| { state: 'no-email' }
	| { state: 'not-invited' }
	| { state: 'invited'; expiresAt: string }
	| { state: 'active'; resetPendingUntil: string | null };

function accountStatus(v: {
	email: string | null;
	passwordHash: string | null;
	passwordTokenExpiresAt: string | null;
}): AccountStatus {
	const pending =
		v.passwordTokenExpiresAt && new Date(v.passwordTokenExpiresAt).getTime() > Date.now()
			? v.passwordTokenExpiresAt
			: null;
	if (v.passwordHash) return { state: 'active', resetPendingUntil: pending };
	if (!v.email) return { state: 'no-email' };
	return pending ? { state: 'invited', expiresAt: pending } : { state: 'not-invited' };
}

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
		// Only the fields the page shows: never send password or token hashes to the browser.
		volunteer: {
			id: volunteer.id,
			name: volunteer.name,
			email: volunteer.email,
			phone: volunteer.phone,
			notes: volunteer.notes,
			isAdmin: volunteer.isAdmin
		},
		account: accountStatus(volunteer),
		isSelf: locals.me?.id === volunteer.id,
		minPasswordLength: MIN_PASSWORD_LENGTH,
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
		const id = parseId(params.id);
		const form = await request.formData();
		const name = requiredText(form, 'name');
		if (!name) return fail(400, { error: 'Name is required.' });
		const email = normalizeEmail(optionalText(form, 'email'));
		if (await emailTaken(locals.db, email, id)) return fail(400, { error: EMAIL_TAKEN });
		await locals.db
			.update(volunteers)
			.set({
				name,
				email,
				phone: optionalText(form, 'phone'),
				notes: optionalText(form, 'notes')
			})
			.where(eq(volunteers.id, id));
		return { saved: true };
	},
	delete: async ({ locals, params }) => {
		requireAdmin(locals);
		const id = parseId(params.id);
		if (locals.me?.id === id) return fail(400, { error: "You can't delete your own account." });
		// Sessions, availability and assignments cascade.
		await locals.db.delete(volunteers).where(eq(volunteers.id, id));
		redirect(303, '/volunteers');
	},
	/** Admin: create a one-time invite (no password yet) or reset link (has a password). */
	passwordLink: async ({ locals, params, url }) => {
		requireAdmin(locals);
		const id = parseId(params.id);
		const volunteer = await locals.db.query.volunteers.findFirst({
			where: eq(volunteers.id, id),
			columns: { name: true, email: true, passwordHash: true }
		});
		if (!volunteer) error(404, 'Volunteer not found');
		if (!volunteer.email) {
			return fail(400, { linkError: 'Add an email address first; it is their sign-in name.' });
		}
		const kind: PasswordLinkKind = volunteer.passwordHash ? 'reset' : 'invite';
		// Admins can't reset their own password from here: that would sign them out with no way back in.
		if (kind === 'reset' && locals.me?.id === id) {
			return fail(400, { linkError: 'Use "Change password" below to change your own password.' });
		}
		const { link, expiresAt } = await issuePasswordLink(locals.db, id, url.origin);
		if (kind === 'reset') {
			// The old password keeps working until the new one is set, but sign them out now.
			await destroyAllSessions(locals.db, id);
		}
		return {
			passwordLink: { kind, link, expiresAt, name: volunteer.name, email: volunteer.email }
		};
	},
	setAdmin: async ({ request, locals, params }) => {
		requireAdmin(locals);
		const id = parseId(params.id);
		const makeAdmin = (await request.formData()).get('isAdmin') === 'true';
		if (!makeAdmin && locals.me?.id === id) {
			return fail(400, { error: "You can't remove your own admin access." });
		}
		await locals.db.update(volunteers).set({ isAdmin: makeAdmin }).where(eq(volunteers.id, id));
		return { adminChanged: true };
	},
	/** Change your own password; keeps this browser signed in and signs out the others. */
	changePassword: async ({ request, locals, params, cookies }) => {
		const id = parseId(params.id);
		if (locals.me?.id !== id) error(403, 'You can only change your own password.');
		const form = await request.formData();
		const current = await locals.db.query.volunteers.findFirst({
			where: eq(volunteers.id, id),
			columns: { passwordHash: true }
		});
		if (!(await verifyPassword(String(form.get('current') ?? ''), current?.passwordHash ?? null))) {
			return fail(400, { passwordError: 'Your current password is incorrect.' });
		}
		const password = String(form.get('password') ?? '');
		const problem = checkNewPassword(password, String(form.get('confirm') ?? ''));
		if (problem) return fail(400, { passwordError: problem });

		await locals.db
			.update(volunteers)
			.set({
				passwordHash: await hashPassword(password),
				passwordTokenHash: null,
				passwordTokenExpiresAt: null
			})
			.where(eq(volunteers.id, id));
		await destroyAllSessions(locals.db, id);
		await createSession(locals.db, cookies, id);
		return { passwordChanged: true };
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
