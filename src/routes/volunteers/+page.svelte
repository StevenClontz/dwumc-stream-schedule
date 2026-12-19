<script lang="ts">
	import { enhance } from '$app/forms';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();
</script>

<h1 class="mb-6 text-2xl font-semibold">Volunteers</h1>

<div class="grid gap-8 md:grid-cols-[1fr_18rem]">
	<ul class="divide-y divide-gray-200 rounded-lg bg-white shadow">
		{#each data.volunteers as volunteer (volunteer.id)}
			<li>
				<a
					href="/volunteers/{volunteer.id}"
					class="flex items-baseline justify-between px-4 py-3 hover:bg-gray-50"
				>
					<span>
						<span class="font-medium">{volunteer.name}</span>
						{#if volunteer.email}<span class="ml-2 text-sm text-gray-500">
								{volunteer.email}
							</span>{/if}
					</span>
					<span class="text-sm text-gray-500">
						{volunteer.assignments.length} assignment{volunteer.assignments.length === 1 ? '' : 's'}
					</span>
				</a>
			</li>
		{:else}
			<li class="px-4 py-6 text-center text-sm text-gray-500">No volunteers yet.</li>
		{/each}
	</ul>

	<form
		method="POST"
		action="?/create"
		use:enhance
		class="space-y-3 self-start rounded-lg bg-white p-4 shadow"
	>
		<h2 class="font-medium">New volunteer</h2>
		<input
			name="name"
			required
			placeholder="Name"
			class="w-full rounded-md border-gray-300 text-sm"
		/>
		<input
			name="email"
			type="email"
			placeholder="Email"
			class="w-full rounded-md border-gray-300 text-sm"
		/>
		<input
			name="phone"
			type="tel"
			placeholder="Phone"
			class="w-full rounded-md border-gray-300 text-sm"
		/>
		<textarea
			name="notes"
			rows="2"
			placeholder="Notes"
			class="w-full rounded-md border-gray-300 text-sm"></textarea>
		{#if form?.error}<p class="text-sm text-red-600">{form.error}</p>{/if}
		{#if form?.created}<p class="text-sm text-green-700">Added {form.created}.</p>{/if}
		<button
			class="w-full rounded-md bg-indigo-600 px-3 py-2 text-sm text-white hover:bg-indigo-500"
		>
			Add volunteer
		</button>
	</form>
</div>
