<script lang="ts">
	import { enhance } from '$app/forms';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	let filter = $state('');
	const matches = $derived(
		data.volunteers.filter((v) => v.name.toLowerCase().includes(filter.trim().toLowerCase()))
	);
</script>

<div class="mx-auto max-w-2xl">
	<h1 class="mb-2 text-2xl font-semibold">Who are you?</h1>
	<p class="mb-6 text-gray-500">Pick your name to see and update your schedule.</p>

	{#if data.me}
		<a
			href="/volunteers/{data.me.id}"
			class="mb-6 block rounded-lg bg-indigo-600 px-4 py-3 text-center font-medium text-white hover:bg-indigo-500"
		>
			Continue as {data.me.name} →
		</a>
	{/if}

	<div class="grid gap-6 md:grid-cols-[1fr_16rem]">
		<section class="rounded-lg bg-white shadow">
			<div class="border-b border-gray-200 p-3">
				<input
					type="search"
					bind:value={filter}
					placeholder="Find your name…"
					aria-label="Find your name"
					class="w-full rounded-md border-gray-300 text-sm"
				/>
			</div>
			<form method="POST" action="?/pick" use:enhance>
				<ul class="max-h-[60vh] divide-y divide-gray-100 overflow-y-auto">
					{#each matches as volunteer (volunteer.id)}
						<li>
							<button
								name="volunteerId"
								value={volunteer.id}
								class="flex w-full items-center justify-between px-4 py-3 text-left hover:bg-gray-50"
							>
								<span>{volunteer.name}</span>
								{#if data.me?.id === volunteer.id}
									<span class="text-xs text-indigo-600">current</span>
								{/if}
							</button>
						</li>
					{:else}
						<li class="px-4 py-6 text-center text-sm text-gray-500">
							{data.volunteers.length ? 'No matches.' : 'No volunteers yet.'}
						</li>
					{/each}
				</ul>
			</form>
		</section>

		<form
			method="POST"
			action="?/create"
			use:enhance
			class="space-y-3 self-start rounded-lg bg-white p-4 shadow"
		>
			<h2 class="font-medium">I'm new</h2>
			<input
				name="name"
				required
				placeholder="Your name"
				value={filter}
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			<input
				name="email"
				type="email"
				placeholder="Email (optional)"
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			<input
				name="phone"
				type="tel"
				placeholder="Phone (optional)"
				class="w-full rounded-md border-gray-300 text-sm"
			/>
			{#if form?.error}<p class="text-sm text-red-600">{form.error}</p>{/if}
			<button
				class="w-full rounded-md bg-indigo-600 px-3 py-2 text-sm text-white hover:bg-indigo-500"
			>
				Add me
			</button>
		</form>
	</div>
</div>
