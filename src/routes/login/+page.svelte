<script lang="ts">
	import { enhance } from '$app/forms';
	import type { PageProps } from './$types';

	let { form }: PageProps = $props();
</script>

<div class="mx-auto mt-24 max-w-sm rounded-lg bg-white p-8 shadow">
	<h1 class="mb-1 text-xl font-semibold">Stream Schedule</h1>
	<p class="mb-6 text-sm text-gray-500">Sign in to continue.</p>
	<form method="POST" use:enhance class="space-y-4">
		<input
			type="email"
			name="email"
			autocomplete="username"
			required
			value={form?.email ?? ''}
			class="w-full rounded-md border-gray-300"
			placeholder="Email"
		/>
		<input
			type="password"
			name="password"
			autocomplete="current-password"
			required
			class="w-full rounded-md border-gray-300"
			placeholder="Password"
		/>
		{#if form?.incorrect}
			<p class="text-sm text-red-600">Email or password is incorrect.</p>
		{/if}
		<button class="w-full rounded-md bg-indigo-600 px-4 py-2 text-white hover:bg-indigo-500">
			Sign in
		</button>
	</form>
	<p class="mt-6 text-xs text-gray-500">
		New here, or forgot your password? Ask a schedule admin for a link to set one.
	</p>
</div>
