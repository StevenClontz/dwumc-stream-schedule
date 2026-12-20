<script lang="ts">
	import { enhance } from '$app/forms';
	import { formatDateTime, todayIso } from '#lib/format.ts';
	import { MAX_OCCURRENCES, weeklyOccurrences } from '#lib/recurrence.ts';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	let showPast = $state(false);
	const today = todayIso();
	const upcoming = $derived(data.events.filter((e) => e.startsAt >= today));
	const past = $derived(data.events.filter((e) => e.startsAt < today).reverse());
	const shown = $derived(showPast ? past : upcoming);

	let startsAt = $state('');
	let repeatWeekly = $state(false);
	let repeatUntil = $state('');
	const occurrences = $derived(
		repeatWeekly && startsAt && repeatUntil ? weeklyOccurrences(startsAt, repeatUntil) : null
	);
</script>

<div class="mb-6 flex items-center justify-between">
	<h1 class="text-2xl font-semibold">Events</h1>
	<button class="text-sm text-indigo-600 hover:underline" onclick={() => (showPast = !showPast)}>
		{showPast ? 'Show upcoming' : `Show past (${past.length})`}
	</button>
</div>

<div class="grid gap-8 md:grid-cols-[1fr_18rem]">
	<ul class="divide-y divide-gray-200 rounded-lg bg-white shadow">
		{#each shown as event (event.id)}
			<li>
				<a href="/events/{event.id}" class="block px-4 py-3 hover:bg-gray-50">
					<div class="flex items-baseline justify-between gap-4">
						<span class="font-medium">{event.title}</span>
						<span class="text-sm whitespace-nowrap text-gray-500">
							{formatDateTime(event.startsAt)}
						</span>
					</div>
					<div class="mt-1 text-sm text-gray-500">
						{#if event.assignments.length}
							{event.assignments.map((a) => a.volunteer.name).join(', ')}
						{:else}
							<span class="text-amber-700">No volunteers assigned</span>
						{/if}
					</div>
				</a>
			</li>
		{:else}
			<li class="px-4 py-6 text-center text-sm text-gray-500">
				No {showPast ? 'past' : 'upcoming'} events.
			</li>
		{/each}
	</ul>

	<form
		method="POST"
		action="?/create"
		use:enhance
		class="space-y-3 self-start rounded-lg bg-white p-4 shadow"
	>
		<h2 class="font-medium">New event</h2>
		<input
			name="title"
			required
			placeholder="Title"
			class="w-full rounded-md border-gray-300 text-sm"
		/>
		<input
			name="startsAt"
			type="datetime-local"
			required
			bind:value={startsAt}
			class="w-full rounded-md border-gray-300 text-sm"
		/>
		<label class="flex items-center gap-2 text-sm">
			<input
				type="checkbox"
				name="repeat"
				value="weekly"
				bind:checked={repeatWeekly}
				class="rounded border-gray-300"
			/>
			Repeat weekly
		</label>
		{#if repeatWeekly}
			<label class="block text-sm">
				<span class="text-gray-600">Until</span>
				<input
					name="repeatUntil"
					type="date"
					required
					min={startsAt.slice(0, 10) || undefined}
					bind:value={repeatUntil}
					class="mt-1 w-full rounded-md border-gray-300 text-sm"
				/>
			</label>
			{#if occurrences}
				<p
					class="text-xs {occurrences.length > MAX_OCCURRENCES ? 'text-red-600' : 'text-gray-500'}"
				>
					{occurrences.length > MAX_OCCURRENCES
						? `More than ${MAX_OCCURRENCES} events; pick an earlier date.`
						: `Creates ${occurrences.length} event${occurrences.length === 1 ? '' : 's'}${
								occurrences.length ? `, last on ${formatDateTime(occurrences.at(-1)!)}` : ''
							}.`}
				</p>
			{/if}
		{/if}
		<textarea
			name="notes"
			rows="2"
			placeholder="Notes"
			class="w-full rounded-md border-gray-300 text-sm"></textarea>
		{#if form?.error}<p class="text-sm text-red-600">{form.error}</p>{/if}
		<button
			class="w-full rounded-md bg-indigo-600 px-3 py-2 text-sm text-white hover:bg-indigo-500"
		>
			{repeatWeekly ? 'Add weekly events' : 'Add event'}
		</button>
	</form>
</div>
