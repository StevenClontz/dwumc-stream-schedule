import { volunteers, type DB } from './db/index.ts';
import { newCalendarToken } from './calendar.ts';
import { optionalText, requiredText } from './forms.ts';

/** Insert a volunteer from a form with name (required), email, phone and notes. */
export async function createVolunteer(
	db: DB,
	form: FormData
): Promise<{ id: number; name: string } | { error: string }> {
	const name = requiredText(form, 'name');
	if (!name) return { error: 'Name is required.' };
	const [created] = await db
		.insert(volunteers)
		.values({
			name,
			email: optionalText(form, 'email'),
			phone: optionalText(form, 'phone'),
			notes: optionalText(form, 'notes'),
			calendarToken: newCalendarToken()
		})
		.returning({ id: volunteers.id, name: volunteers.name });
	return created;
}
