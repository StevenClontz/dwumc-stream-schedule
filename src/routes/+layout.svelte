<script lang="ts">
	import './layout.css';
	import favicon from '#lib/assets/favicon.svg';
	import { page } from '$app/state';
	import type { LayoutProps } from './$types';

	let { children }: LayoutProps = $props();

	const links = [
		{ href: '/events', label: 'Events' },
		{ href: '/volunteers', label: 'Volunteers' }
	];
</script>

<svelte:head>
	<link rel="icon" href={favicon} />
	<title>Stream Schedule</title>
</svelte:head>

<div class="min-h-screen bg-gray-50 text-gray-900">
	{#if page.url.pathname !== '/login'}
		<header class="border-b border-gray-200 bg-white">
			<nav class="mx-auto flex max-w-5xl items-center gap-6 px-4 py-3">
				<a href="/" class="font-semibold">Stream Schedule</a>
				{#each links as link (link.href)}
					<a
						href={link.href}
						class="text-sm {page.url.pathname.startsWith(link.href)
							? 'font-medium text-indigo-600'
							: 'text-gray-600 hover:text-gray-900'}"
					>
						{link.label}
					</a>
				{/each}
				<form method="POST" action="/logout" class="ml-auto">
					<button class="text-sm text-gray-500 hover:text-gray-900">Log out</button>
				</form>
			</nav>
		</header>
	{/if}
	<main class="mx-auto max-w-5xl px-4 py-8">
		{@render children()}
	</main>
</div>
