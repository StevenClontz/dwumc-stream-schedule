<script lang="ts">
	import { enhance } from '$app/forms';
	import AvailabilityPicker from '#lib/components/AvailabilityPicker.svelte';
	import { formatDateTime } from '#lib/format.ts';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const assignedCount = $derived(data.rows.filter((r) => r.assigned).length);
</script>

<a href="/events" class="text-sm text-indigo-600 hover:underline">← All events</a>

<div class="mt-2 mb-6">
	<h1 class="text-2xl font-semibold">{data.event.title}</h1>
	<p class="text-gray-500">{formatDateTime(data.event.startsAt)}</p>
</div>

<div class="grid gap-8 md:grid-cols-[1fr_18rem]">
	<section class="rounded-lg bg-white shadow">
		<h2 class="border-b border-gray-200 px-4 py-3 font-medium">
			Volunteers <span class="text-sm font-normal text-gray-500">({assignedCount} assigned)</span>
		</h2>
		<table class="w-full text-sm">
			<thead class="text-left text-xs text-gray-500 uppercase">
				<tr>
					<th class="px-4 py-2">Name</th>
					<th class="px-4 py-2">Availability</th>
					<th class="px-4 py-2 text-right">Assignment</th>
				</tr>
			</thead>
			<tbody class="divide-y divide-gray-100">
				{#each data.rows as row (row.volunteer.id)}
					<tr class={row.assigned ? 'bg-indigo-50/50' : ''}>
						<td class="px-4 py-2">
							<a href="/volunteers/{row.volunteer.id}" class="hover:underline">
								{row.volunteer.name}
							</a>
						</td>
						<td class="px-4 py-2">
							<AvailabilityPicker status={row.status} hidden={{ volunteerId: row.volunteer.id }} />
						</td>
						<td class="px-4 py-2 text-right">
							<form method="POST" action={row.assigned ? '?/unassign' : '?/assign'} use:enhance>
								<input type="hidden" name="volunteerId" value={row.volunteer.id} />
								{#if row.assigned}
									<button
										class="rounded-md bg-indigo-600 px-3 py-1 text-xs text-white hover:bg-indigo-500"
									>
										Assigned ✓
									</button>
								{:else}
									<button
										class="rounded-md px-3 py-1 text-xs text-gray-700 ring-1 ring-gray-300 hover:bg-gray-50"
									>
										Assign
									</button>
								{/if}
							</form>
						</td>
					</tr>
				{:else}
					<tr>
						<td colspan="3" class="px-4 py-6 text-center text-gray-500">
							No volunteers yet. <a href="/volunteers" class="text-indigo-600 hover:underline">
								Add some
							</a>.
						</td>
					</tr>
				{/each}
			</tbody>
		</table>
	</section>

	<div class="space-y-4 self-start">
		<form
			method="POST"
			action="?/update"
			use:enhance={() =>
				async ({ update }) =>
					update({ reset: false })}
			class="space-y-3 rounded-lg bg-white p-4 shadow"
		>
			<h2 class="font-medium">Edit event</h2>
			<input
				name="title"
				required
				value={data.event.title}
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			<input
				name="startsAt"
				type="datetime-local"
				required
				value={data.event.startsAt}
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			<textarea
				name="notes"
				rows="3"
				placeholder="Notes"
				class="w-full rounded-md border-gray-300 text-sm">{data.event.notes ?? ''}</textarea
			>
			{#if form && 'error' in form}<p class="text-sm text-red-600">{form.error}</p>{/if}
			{#if form && 'saved' in form}<p class="text-sm text-green-700">Saved.</p>{/if}
			<button
				class="w-full rounded-md bg-indigo-600 px-3 py-2 text-sm text-white hover:bg-indigo-500"
			>
				Save
			</button>
		</form>
		<form
			method="POST"
			action="?/delete"
			use:enhance={({ cancel }) => {
				if (!confirm('Delete this event and its assignments?')) cancel();
			}}
		>
			<button
				class="w-full rounded-md px-3 py-2 text-sm text-red-600 ring-1 ring-red-200 hover:bg-red-50"
			>
				Delete event
			</button>
		</form>
	</div>
</div>
