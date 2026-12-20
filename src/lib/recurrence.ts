/** Upper bound on occurrences created at once (about four years of weekly events). */
export const MAX_OCCURRENCES = 208;

const LOCAL_DATE_TIME = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/;
const DATE = /^\d{4}-\d{2}-\d{2}$/;

const pad = (n: number) => String(n).padStart(2, '0');

/**
 * Weekly occurrences of a local date-time ("2027-01-03T10:30"), from `startsAt` through the
 * end of `untilDate` ("2027-03-28"). Arithmetic is done on calendar fields in UTC, so the
 * wall-clock time stays fixed across daylight-saving changes.
 * Returns null if either input is malformed.
 */
export function weeklyOccurrences(startsAt: string, untilDate: string): string[] | null {
	const m = LOCAL_DATE_TIME.exec(startsAt);
	if (!m || !DATE.test(untilDate)) return null;
	const [, y, mo, d, h, mi] = m.map(Number);
	const start = Date.UTC(y, mo - 1, d);
	if (Number.isNaN(start)) return null;

	const time = `T${pad(h)}:${pad(mi)}`;
	const result: string[] = [];
	for (let i = 0; i < MAX_OCCURRENCES + 1; i++) {
		const date = new Date(start + i * 7 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
		if (date > untilDate) break;
		result.push(date + time);
	}
	return result;
}
