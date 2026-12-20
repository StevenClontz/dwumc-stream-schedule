<script lang="ts">
	import { enhance } from '$app/forms';
	import AvailabilityPicker from '#lib/components/AvailabilityPicker.svelte';
	import { formatDateTime } from '#lib/format.ts';
	import { passwordEmail } from '#lib/emailText.ts';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const isAdmin = $derived(data.role === 'admin');
	const webcalUrl = $derived(data.calendarUrl.replace(/^https?:/, 'webcal:'));

	/** Which Copy button was clicked last, so it can say "Copied". */
	let copied = $state<string | null>(null);
	async function copy(key: string, text: string) {
		await navigator.clipboard.writeText(text);
		copied = key;
		setTimeout(() => {
			if (copied === key) copied = null;
		}, 2000);
	}

	const linkResult = $derived(form && 'passwordLink' in form ? form.passwordLink : null);
	const draft = $derived(linkResult ? passwordEmail(linkResult) : null);
	const mailto = $derived(
		linkResult && draft
			? `mailto:${encodeURIComponent(linkResult.email)}?subject=${encodeURIComponent(draft.subject)}&body=${encodeURIComponent(draft.body)}`
			: null
	);
	const showSidebar = $derived(isAdmin || data.isSelf);

	function formatDate(iso: string) {
		return new Date(iso).toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
	}
</script>

{#if isAdmin}
	<a href="/volunteers" class="text-sm text-indigo-600 hover:underline">← All volunteers</a>
{/if}
<h1 class="mt-2 mb-6 flex items-center gap-2 text-2xl font-semibold">
	{data.volunteer.name}
	{#if data.volunteer.isAdmin}
		<span class="rounded bg-amber-100 px-1.5 py-0.5 text-xs font-medium text-amber-800">Admin</span>
	{/if}
</h1>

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
			onclick={() => copy('calendar', data.calendarUrl)}
			class="rounded-md px-3 py-1.5 text-sm text-gray-700 ring-1 ring-gray-300 hover:bg-gray-50"
		>
			{copied === 'calendar' ? 'Copied' : 'Copy'}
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

<div class="grid gap-8 {showSidebar ? 'md:grid-cols-[1fr_18rem]' : ''}">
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
			<section class="space-y-3 rounded-lg bg-white p-4 shadow">
				<h2 class="font-medium">Sign-in</h2>
				<p class="text-sm text-gray-600">
					{#if data.account.state === 'no-email'}
						No email yet. Add one above so they can sign in.
					{:else if data.account.state === 'not-invited'}
						Not invited yet.
					{:else if data.account.state === 'invited'}
						Invite sent; the link expires {formatDate(data.account.expiresAt)}.
					{:else}
						Active.
						{#if data.account.resetPendingUntil}
							A reset link is open until {formatDate(data.account.resetPendingUntil)}.
						{/if}
					{/if}
				</p>
				{#if data.account.state !== 'no-email' && !(data.isSelf && data.account.state === 'active')}
					<form method="POST" action="?/passwordLink" use:enhance>
						<button
							class="w-full rounded-md px-3 py-2 text-sm text-gray-700 ring-1 ring-gray-300 hover:bg-gray-50"
						>
							{#if data.account.state === 'active'}
								Make reset-password link
							{:else if data.account.state === 'invited'}
								Make a new invite link
							{:else}
								Make invite link
							{/if}
						</button>
					</form>
				{/if}
				{#if form && 'linkError' in form}<p class="text-sm text-red-600">{form.linkError}</p>{/if}

				{#if linkResult && draft && mailto}
					<div class="space-y-2 rounded-md bg-indigo-50 p-3 text-sm">
						<p class="text-xs text-indigo-900">
							{linkResult.kind === 'reset'
								? 'They have been signed out. Send them this email:'
								: 'Send them this email:'}
						</p>
						<div class="text-xs text-gray-600">To: {linkResult.email}</div>
						<div class="flex gap-2">
							<input
								readonly
								value={draft.subject}
								aria-label="Email subject"
								onfocus={(e) => e.currentTarget.select()}
								class="min-w-0 flex-1 rounded-md border-gray-300 bg-white text-xs"
							/>
							<button
								type="button"
								onclick={() => copy('subject', draft.subject)}
								class="rounded-md bg-white px-2 text-xs ring-1 ring-gray-300 hover:bg-gray-50"
							>
								{copied === 'subject' ? 'Copied' : 'Copy'}
							</button>
						</div>
						<textarea
							readonly
							rows="8"
							aria-label="Email body"
							onfocus={(e) => e.currentTarget.select()}
							class="w-full rounded-md border-gray-300 bg-white text-xs">{draft.body}</textarea
						>
						<div class="flex gap-2">
							<button
								type="button"
								onclick={() => copy('body', draft.body)}
								class="flex-1 rounded-md bg-white px-2 py-1 text-xs ring-1 ring-gray-300 hover:bg-gray-50"
							>
								{copied === 'body' ? 'Copied' : 'Copy body'}
							</button>
							<a
								href={mailto}
								class="flex-1 rounded-md bg-indigo-600 px-2 py-1 text-center text-xs text-white hover:bg-indigo-500"
							>
								Open in email app
							</a>
						</div>
						<p class="text-xs text-gray-500">
							This link is shown only once. Make a new one if you lose it.
						</p>
					</div>
				{/if}

				{#if !data.isSelf}
					<form method="POST" action="?/setAdmin" use:enhance>
						<input type="hidden" name="isAdmin" value={String(!data.volunteer.isAdmin)} />
						<button class="text-xs text-gray-600 hover:underline">
							{data.volunteer.isAdmin ? 'Remove admin access' : 'Make admin'}
						</button>
					</form>
				{/if}
			</section>
			{#if !data.isSelf}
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
			{/if}
		</div>
	{/if}
	{#if data.isSelf}
		<form
			method="POST"
			action="?/changePassword"
			use:enhance
			class="space-y-3 self-start rounded-lg bg-white p-4 shadow {isAdmin ? 'md:col-start-2' : ''}"
		>
			<h2 class="font-medium">Change password</h2>
			<input
				type="password"
				name="current"
				autocomplete="current-password"
				required
				placeholder="Current password"
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			<input
				type="password"
				name="password"
				autocomplete="new-password"
				required
				minlength={data.minPasswordLength}
				placeholder="New password ({data.minPasswordLength}+ characters)"
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			<input
				type="password"
				name="confirm"
				autocomplete="new-password"
				required
				placeholder="New password again"
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			{#if form && 'passwordError' in form}
				<p class="text-sm text-red-600">{form.passwordError}</p>
			{/if}
			{#if form && 'passwordChanged' in form}
				<p class="text-sm text-green-700">Password changed. Other devices were signed out.</p>
			{/if}
			<button
				class="w-full rounded-md bg-indigo-600 px-3 py-2 text-sm text-white hover:bg-indigo-500"
			>
				Change password
			</button>
		</form>
	{/if}
</div>
