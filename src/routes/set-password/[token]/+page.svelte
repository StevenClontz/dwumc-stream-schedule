<script lang="ts">
	import { enhance } from '$app/forms';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();
</script>

<div class="mx-auto mt-24 max-w-sm rounded-lg bg-white p-8 shadow">
	<h1 class="mb-1 text-xl font-semibold">Stream Schedule</h1>
	{#if data.valid}
		<p class="mb-6 text-sm text-gray-500">
			Hi {data.name}, choose a password. You'll sign in with <strong>{data.email}</strong>.
		</p>
		<form method="POST" use:enhance class="space-y-4">
			<!-- Lets password managers save the right username. -->
			<input type="hidden" name="username" autocomplete="username" value={data.email} />
			<input
				type="password"
				name="password"
				autocomplete="new-password"
				required
				minlength={data.minLength}
				class="w-full rounded-md border-gray-300"
				placeholder="New password (at least {data.minLength} characters)"
			/>
			<input
				type="password"
				name="confirm"
				autocomplete="new-password"
				required
				class="w-full rounded-md border-gray-300"
				placeholder="Type it again"
			/>
			{#if form?.error}<p class="text-sm text-red-600">{form.error}</p>{/if}
			<button class="w-full rounded-md bg-indigo-600 px-4 py-2 text-white hover:bg-indigo-500">
				Set password
			</button>
		</form>
	{:else}
		<p class="mt-4 text-sm text-gray-700">
			This link has expired or was already used. Ask a schedule admin for a new one.
		</p>
		<a href="/login" class="mt-6 inline-block text-sm text-indigo-600 hover:underline">
			Go to sign in
		</a>
	{/if}
</div>
