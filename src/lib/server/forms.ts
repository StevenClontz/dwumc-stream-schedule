import { error } from '@sveltejs/kit';
import { availabilityStatuses, type AvailabilityStatus } from './db/schema';

/** Trimmed string field, or null when blank/missing. */
export function optionalText(form: FormData, key: string): string | null {
	const value = form.get(key);
	if (typeof value !== 'string') return null;
	const trimmed = value.trim();
	return trimmed === '' ? null : trimmed;
}

export function requiredText(form: FormData, key: string): string | undefined {
	return optionalText(form, key) ?? undefined;
}

export function parseId(value: FormDataEntryValue | string | null | undefined): number {
	const id = Number(value);
	if (!Number.isInteger(id) || id <= 0) error(400, 'Invalid id');
	return id;
}

/** A status, or null meaning "clear availability". */
export function parseStatus(form: FormData): AvailabilityStatus | null {
	const value = form.get('status');
	if (value === '' || value === null) return null;
	if (!availabilityStatuses.includes(value as AvailabilityStatus)) error(400, 'Invalid status');
	return value as AvailabilityStatus;
}
