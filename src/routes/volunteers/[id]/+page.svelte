<script lang="ts">
	import { enhance } from '$app/forms';
	import AvailabilityPicker from '#lib/components/AvailabilityPicker.svelte';
	import { formatDateTime } from '#lib/format.ts';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const isAdmin = $derived(data.role === 'admin');
	const webcalUrl = $derived(data.calendarUrl.replace(/^https?:/, 'webcal:'));

	let copied = $state(false);
	async function copyCalendarUrl() {
		await navigator.clipboard.writeText(data.calendarUrl);
		copied = true;
		setTimeout(() => (copied = false), 2000);
	}
</script>

{#if isAdmin}
	<a href="/volunteers" class="text-sm text-indigo-600 hover:underline">← All volunteers</a>
{/if}
<h1 class="mt-2 mb-6 text-2xl font-semibold">{data.volunteer.name}</h1>

<section class="mb-8 rounded-lg bg-white p-4 shadow">
	<div class="flex flex-wrap items-center gap-3">
		<h2 class="mr-auto font-medium">Calendar</h2>
		<a
			href={webcalUrl}
			class="rounded-md bg-indigo-600 px-3 py-1.5 text-sm text-white hover:bg-indigo-500"
		>
			Subscribe
		</a>
		<a
			href="{data.calendarUrl}?download"
			class="rounded-md px-3 py-1.5 text-sm text-gray-700 ring-1 ring-gray-300 hover:bg-gray-50"
		>
			Download .ics
		</a>
	</div>
	<div class="mt-3 flex gap-2">
		<input
			readonly
			value={data.calendarUrl}
			aria-label="Calendar feed URL"
			onfocus={(e) => e.currentTarget.select()}
			class="min-w-0 flex-1 rounded-md border-gray-300 bg-gray-50 font-mono text-xs text-gray-600"
		/>
		<button
			type="button"
			onclick={copyCalendarUrl}
			class="rounded-md px-3 py-1.5 text-sm text-gray-700 ring-1 ring-gray-300 hover:bg-gray-50"
		>
			{copied ? 'Copied' : 'Copy'}
		</button>
	</div>
	<div class="mt-2 flex flex-wrap items-center justify-between gap-2 text-xs text-gray-500">
		<p>
			Shows events {isAdmin ? 'this volunteer is' : "you're"} assigned to. To add it to Google Calendar,
			use "From URL" with the link above. Keep this link private.
		</p>
		<form
			method="POST"
			action="?/resetCalendar"
			use:enhance={({ cancel }) => {
				if (!confirm('Reset the calendar link? Existing subscriptions will stop updating.'))
					cancel();
			}}
		>
			<button class="text-red-600 hover:underline">Reset link</button>
		</form>
	</div>
	{#if form && 'calendarReset' in form}
		<p class="mt-2 text-xs text-green-700">New link created. Subscribe again with the new link.</p>
	{/if}
</section>

<div class="grid gap-8 {isAdmin ? 'md:grid-cols-[1fr_18rem]' : ''}">
	<section class="rounded-lg bg-white shadow">
		<h2 class="border-b border-gray-200 px-4 py-3 font-medium">Upcoming events</h2>
		<table class="w-full text-sm">
			<thead class="text-left text-xs text-gray-500 uppercase">
				<tr>
					<th class="px-4 py-2">Event</th>
					<th class="px-4 py-2">Available?</th>
					<th class="px-4 py-2 text-right">Assignment</th>
				</tr>
			</thead>
			<tbody class="divide-y divide-gray-100">
				{#each data.rows as row (row.event.id)}
					<tr class={row.assigned ? 'bg-indigo-50/50' : ''}>
						<td class="px-4 py-2">
							{#if isAdmin}
								<a href="/events/{row.event.id}" class="font-medium hover:underline">
									{row.event.title}
								</a>
							{:else}
								<span class="font-medium">{row.event.title}</span>
							{/if}
							<div class="text-xs text-gray-500">{formatDateTime(row.event.startsAt)}</div>
						</td>
						<td class="px-4 py-2">
							<AvailabilityPicker status={row.status} hidden={{ eventId: row.event.id }} />
						</td>
						<td class="px-4 py-2 text-right">
							{#if isAdmin}
								<form method="POST" action={row.assigned ? '?/unassign' : '?/assign'} use:enhance>
									<input type="hidden" name="eventId" value={row.event.id} />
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
							{:else if row.assigned}
								<span
									class="rounded-md bg-indigo-600 px-3 py-1 text-xs text-white"
									title="Assignments are made by an admin"
								>
									Assigned ✓
								</span>
							{/if}
						</td>
					</tr>
				{:else}
					<tr>
						<td colspan="3" class="px-4 py-6 text-center text-gray-500">No upcoming events.</td>
					</tr>
				{/each}
			</tbody>
		</table>
	</section>

	{#if isAdmin}
		<div class="space-y-4 self-start">
			<form
				method="POST"
				action="?/update"
				use:enhance={() =>
					async ({ update }) =>
						update({ reset: false })}
				class="space-y-3 rounded-lg bg-white p-4 shadow"
			>
				<h2 class="font-medium">Details</h2>
				<input
					name="name"
					required
					value={data.volunteer.name}
					class="w-full rounded-md border-gray-300 text-sm"
				/>
				<input
					name="email"
					type="email"
					placeholder="Email"
					value={data.volunteer.email ?? ''}
					class="w-full rounded-md border-gray-300 text-sm"
				/>
				<input
					name="phone"
					type="tel"
					placeholder="Phone"
					value={data.volunteer.phone ?? ''}
					class="w-full rounded-md border-gray-300 text-sm"
				/>
				<textarea
					name="notes"
					rows="3"
					placeholder="Notes"
					class="w-full rounded-md border-gray-300 text-sm">{data.volunteer.notes ?? ''}</textarea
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
					if (!confirm('Delete this volunteer and their availability/assignments?')) cancel();
				}}
			>
				<button
					class="w-full rounded-md px-3 py-2 text-sm text-red-600 ring-1 ring-red-200 hover:bg-red-50"
				>
					Delete volunteer
				</button>
			</form>
		</div>
	{/if}
</div>
