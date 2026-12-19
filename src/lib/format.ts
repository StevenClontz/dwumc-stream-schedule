/** Format a stored local date-time string ("2027-01-03T10:30") for display. */
export function formatDateTime(value: string): string {
	const date = new Date(value);
	if (Number.isNaN(date.getTime())) return value;
	return date.toLocaleString(undefined, {
		weekday: 'short',
		month: 'short',
		day: 'numeric',
		year: 'numeric',
		hour: 'numeric',
		minute: '2-digit'
	});
}

/** Today's date as "YYYY-MM-DD", used to split upcoming and past events. */
export function todayIso(): string {
	return new Date().toISOString().slice(0, 10);
}

export const statusStyles: Record<string, string> = {
	yes: 'bg-green-100 text-green-800 ring-green-600/20',
	maybe: 'bg-amber-100 text-amber-800 ring-amber-600/20',
	no: 'bg-red-100 text-red-800 ring-red-600/20',
	unset: 'bg-gray-100 text-gray-600 ring-gray-500/20'
};
