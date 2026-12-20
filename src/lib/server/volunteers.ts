import { eq } from 'drizzle-orm';
import { volunteers, type DB } from './db/index.ts';
import { newCalendarToken } from './calendar.ts';
import { optionalText, requiredText } from './forms.ts';
import { normalizeEmail } from './auth.ts';

export const EMAIL_TAKEN = 'That email is already used by another volunteer.';

/** True when another volunteer (not `exceptId`) already has this email. */
export async function emailTaken(
	db: DB,
	email: string | null,
	exceptId?: number
): Promise<boolean> {
	if (!email) return false;
	const found = await db.query.volunteers.findFirst({
		where: eq(volunteers.email, email),
		columns: { id: true }
	});
	return !!found && found.id !== exceptId;
}

/** Insert a volunteer from a form with name (required), email, phone and notes. */
export async function createVolunteer(
	db: DB,
	form: FormData
): Promise<{ id: number; name: string } | { error: string }> {
	const name = requiredText(form, 'name');
	if (!name) return { error: 'Name is required.' };
	const email = normalizeEmail(optionalText(form, 'email'));
	if (await emailTaken(db, email)) return { error: EMAIL_TAKEN };
	const [created] = await db
		.insert(volunteers)
		.values({
			name,
			email,
			phone: optionalText(form, 'phone'),
			notes: optionalText(form, 'notes'),
			calendarToken: newCalendarToken()
		})
		.returning({ id: volunteers.id, name: volunteers.name });
	return created;
}
