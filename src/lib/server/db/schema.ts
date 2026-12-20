import { relations, sql } from 'drizzle-orm';
import { check, index, integer, primaryKey, sqliteTable, text } from 'drizzle-orm/sqlite-core';

export const availabilityStatuses = ['yes', 'maybe', 'no'] as const;
export type AvailabilityStatus = (typeof availabilityStatuses)[number];

export const volunteers = sqliteTable('volunteers', {
	id: integer('id').primaryKey({ autoIncrement: true }),
	name: text('name').notNull(),
	/** Login identity: stored trimmed and lowercased. Unique, but NULL is allowed. */
	email: text('email').unique(),
	phone: text('phone'),
	notes: text('notes'),
	/** Random secret for the personal calendar feed URL (/calendar/{token}.ics). */
	calendarToken: text('calendar_token').unique(),
	/** PBKDF2 hash; NULL means this volunteer can't sign in (not invited yet). */
	passwordHash: text('password_hash'),
	isAdmin: integer('is_admin', { mode: 'boolean' }).notNull().default(false),
	/** SHA-256 of the outstanding invite/reset link token, if any. */
	passwordTokenHash: text('password_token_hash').unique(),
	/** ISO timestamp after which the invite/reset link stops working. */
	passwordTokenExpiresAt: text('password_token_expires_at'),
	createdAt: text('created_at')
		.notNull()
		.default(sql`CURRENT_TIMESTAMP`)
});

/** Signed-in browsers. The cookie holds a random token; only its SHA-256 is stored. */
export const sessions = sqliteTable(
	'sessions',
	{
		idHash: text('id_hash').primaryKey(),
		volunteerId: integer('volunteer_id')
			.notNull()
			.references(() => volunteers.id, { onDelete: 'cascade' }),
		/** ISO timestamp. */
		expiresAt: text('expires_at').notNull()
	},
	(t) => [index('sessions_volunteer_id_idx').on(t.volunteerId)]
);

export const events = sqliteTable(
	'events',
	{
		id: integer('id').primaryKey({ autoIncrement: true }),
		title: text('title').notNull(),
		/** Local date-time string, e.g. "2027-01-03T10:30". */
		startsAt: text('starts_at').notNull(),
		notes: text('notes'),
		createdAt: text('created_at')
			.notNull()
			.default(sql`CURRENT_TIMESTAMP`)
	},
	(t) => [index('events_starts_at_idx').on(t.startsAt)]
);

export const availability = sqliteTable(
	'availability',
	{
		volunteerId: integer('volunteer_id')
			.notNull()
			.references(() => volunteers.id, { onDelete: 'cascade' }),
		eventId: integer('event_id')
			.notNull()
			.references(() => events.id, { onDelete: 'cascade' }),
		status: text('status', { enum: availabilityStatuses }).notNull()
	},
	(t) => [
		primaryKey({ columns: [t.volunteerId, t.eventId] }),
		check('availability_status_check', sql`${t.status} IN ('yes', 'maybe', 'no')`)
	]
);

/** Many volunteers can be assigned to one event, and vice versa. */
export const assignments = sqliteTable(
	'assignments',
	{
		volunteerId: integer('volunteer_id')
			.notNull()
			.references(() => volunteers.id, { onDelete: 'cascade' }),
		eventId: integer('event_id')
			.notNull()
			.references(() => events.id, { onDelete: 'cascade' })
	},
	(t) => [primaryKey({ columns: [t.volunteerId, t.eventId] })]
);

export const volunteersRelations = relations(volunteers, ({ many }) => ({
	availability: many(availability),
	assignments: many(assignments)
}));

export const eventsRelations = relations(events, ({ many }) => ({
	availability: many(availability),
	assignments: many(assignments)
}));

export const availabilityRelations = relations(availability, ({ one }) => ({
	volunteer: one(volunteers, { fields: [availability.volunteerId], references: [volunteers.id] }),
	event: one(events, { fields: [availability.eventId], references: [events.id] })
}));

export const assignmentsRelations = relations(assignments, ({ one }) => ({
	volunteer: one(volunteers, { fields: [assignments.volunteerId], references: [volunteers.id] }),
	event: one(events, { fields: [assignments.eventId], references: [events.id] })
}));

export type Volunteer = typeof volunteers.$inferSelect;
export type NewVolunteer = typeof volunteers.$inferInsert;
export type Event = typeof events.$inferSelect;
export type NewEvent = typeof events.$inferInsert;
export type Availability = typeof availability.$inferSelect;
export type Assignment = typeof assignments.$inferSelect;
