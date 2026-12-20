// Minimal RFC 5545 calendar builder for a volunteer's assignments.

export interface CalendarEvent {
	id: number;
	title: string;
	/** Local date-time without zone, e.g. "2027-01-03T10:30". Emitted as floating time. */
	startsAt: string;
	notes: string | null;
	servingNames: string[];
}

const PRODID = '-//dwumc-stream-schedule//Stream Schedule//EN';
const UID_DOMAIN = 'dwumc-stream-schedule';

/** Escape a TEXT value: backslash, semicolon, comma and newlines. */
export function escapeText(value: string): string {
	return value
		.replace(/\\/g, '\\\\')
		.replace(/;/g, '\\;')
		.replace(/,/g, '\\,')
		.replace(/\r\n|\r|\n/g, '\\n');
}

/** Fold a content line to at most 75 octets per line, never splitting a UTF-8 character. */
export function foldLine(line: string): string {
	const encoder = new TextEncoder();
	const parts: string[] = [];
	let current = '';
	let currentBytes = 0;
	for (const char of line) {
		const size = encoder.encode(char).length;
		// Continuation lines start with a space, which counts toward their 75 octets.
		const limit = parts.length === 0 ? 75 : 74;
		if (currentBytes + size > limit) {
			parts.push(current);
			current = '';
			currentBytes = 0;
		}
		current += char;
		currentBytes += size;
	}
	parts.push(current);
	return parts.join('\r\n ');
}

/** "2027-01-03T10:30" → "20270103T103000" (floating local time). Null if malformed. */
export function toIcsLocal(startsAt: string): string | null {
	const m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2}))?$/.exec(startsAt);
	return m ? `${m[1]}${m[2]}${m[3]}T${m[4]}${m[5]}${m[6] ?? '00'}` : null;
}

function utcStamp(date: Date): string {
	return date
		.toISOString()
		.replace(/[-:]/g, '')
		.replace(/\.\d{3}/, '');
}

export function buildCalendar(
	{ name, events }: { name: string; events: CalendarEvent[] },
	now: Date = new Date()
): string {
	const stamp = utcStamp(now);
	const lines = [
		'BEGIN:VCALENDAR',
		'VERSION:2.0',
		`PRODID:${PRODID}`,
		'CALSCALE:GREGORIAN',
		'METHOD:PUBLISH',
		`X-WR-CALNAME:${escapeText(`Stream Schedule – ${name}`)}`,
		'REFRESH-INTERVAL;VALUE=DURATION:PT1H',
		'X-PUBLISHED-TTL:PT1H'
	];

	for (const event of events) {
		const start = toIcsLocal(event.startsAt);
		if (!start) continue;
		const description = [
			event.notes,
			event.servingNames.length ? `Serving: ${event.servingNames.join(', ')}` : null
		]
			.filter(Boolean)
			.join('\n\n');
		lines.push(
			'BEGIN:VEVENT',
			`UID:event-${event.id}@${UID_DOMAIN}`,
			`DTSTAMP:${stamp}`,
			`DTSTART:${start}`,
			'DURATION:PT1H',
			`SUMMARY:${escapeText(event.title)}`
		);
		if (description) lines.push(`DESCRIPTION:${escapeText(description)}`);
		lines.push('END:VEVENT');
	}

	lines.push('END:VCALENDAR');
	return lines.map(foldLine).join('\r\n') + '\r\n';
}
