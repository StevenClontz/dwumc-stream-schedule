<script lang="ts">
	import { enhance } from '$app/forms';
	import type { PageProps } from './$types';

	let { form }: PageProps = $props();
</script>

<div class="mx-auto mt-24 max-w-sm rounded-lg bg-white p-8 shadow">
	<h1 class="mb-1 text-xl font-semibold">Stream Schedule</h1>
	<p class="mb-6 text-sm text-gray-500">Enter the password to continue.</p>
	<form method="POST" use:enhance class="space-y-4">
		<input
			type="password"
			name="password"
			autocomplete="current-password"
			required
			class="w-full rounded-md border-gray-300"
			placeholder="Password"
		/>
		{#if form?.incorrect}
			<p class="text-sm text-red-600">That password isn't right.</p>
		{/if}
		<button class="w-full rounded-md bg-indigo-600 px-4 py-2 text-white hover:bg-indigo-500">
			Enter
		</button>
	</form>
</div>
