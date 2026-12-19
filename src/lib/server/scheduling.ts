import { and, eq } from 'drizzle-orm';
import { assignments, availability, type AvailabilityStatus, type DB } from './db';

export async function setAvailability(
	db: DB,
	volunteerId: number,
	eventId: number,
	status: AvailabilityStatus | null
) {
	const match = and(eq(availability.volunteerId, volunteerId), eq(availability.eventId, eventId));
	if (status === null) {
		await db.delete(availability).where(match);
		return;
	}
	await db
		.insert(availability)
		.values({ volunteerId, eventId, status })
		.onConflictDoUpdate({
			target: [availability.volunteerId, availability.eventId],
			set: { status }
		});
}

export async function assign(db: DB, volunteerId: number, eventId: number) {
	await db.insert(assignments).values({ volunteerId, eventId }).onConflictDoNothing();
}

export async function unassign(db: DB, volunteerId: number, eventId: number) {
	await db
		.delete(assignments)
		.where(and(eq(assignments.volunteerId, volunteerId), eq(assignments.eventId, eventId)));
}
