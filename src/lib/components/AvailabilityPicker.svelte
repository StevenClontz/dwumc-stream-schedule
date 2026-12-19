<script lang="ts">
	import { enhance } from '$app/forms';
	import { statusStyles } from '#lib/format.ts';
	import type { AvailabilityStatus } from '#lib/types.ts';

	let {
		status,
		hidden
	}: {
		status: AvailabilityStatus | null | undefined;
		/** Hidden fields identifying the volunteer/event pair. */
		hidden: Record<string, string | number>;
	} = $props();

	const options: { value: AvailabilityStatus | ''; label: string }[] = [
		{ value: 'yes', label: 'Yes' },
		{ value: 'maybe', label: 'Maybe' },
		{ value: 'no', label: 'No' },
		{ value: '', label: 'Clear' }
	];
</script>

<form method="POST" action="?/setAvailability" use:enhance class="inline-flex gap-1">
	{#each Object.entries(hidden) as [name, value] (name)}
		<input type="hidden" {name} {value} />
	{/each}
	{#each options as option (option.value)}
		{@const active = (status ?? '') === option.value}
		<button
			name="status"
			value={option.value}
			class="rounded-md px-2 py-1 text-xs font-medium ring-1 ring-inset {active
				? statusStyles[option.value || 'unset']
				: 'bg-white text-gray-500 ring-gray-300 hover:bg-gray-50'}"
			aria-pressed={active}
		>
			{option.label}
		</button>
	{/each}
</form>
