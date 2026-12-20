import { eq } from 'drizzle-orm';
import { volunteers, type DB } from './db/index.ts';

export const CALENDAR_TOKEN_PATTERN = /^[0-9a-f]{32}$/;

/** 128 random bits as hex. Stored, never derived, so it can't be computed from a password. */
export function newCalendarToken(): string {
	const bytes = crypto.getRandomValues(new Uint8Array(16));
	return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

/** Return the volunteer's token, creating one for rows that predate calendar feeds. */
export async function ensureCalendarToken(
	db: DB,
	volunteer: { id: number; calendarToken: string | null }
): Promise<string> {
	if (volunteer.calendarToken) return volunteer.calendarToken;
	return resetCalendarToken(db, volunteer.id);
}

/** Replace the token, which invalidates any previously shared feed URL. */
export async function resetCalendarToken(db: DB, volunteerId: number): Promise<string> {
	const token = newCalendarToken();
	await db.update(volunteers).set({ calendarToken: token }).where(eq(volunteers.id, volunteerId));
	return token;
}
