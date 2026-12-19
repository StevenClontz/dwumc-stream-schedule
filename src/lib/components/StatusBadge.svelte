<script lang="ts">
	import { statusStyles } from '#lib/format.ts';
	import type { AvailabilityStatus } from '#lib/types.ts';

	let { status }: { status: AvailabilityStatus | null | undefined } = $props();
</script>

<span
	class="inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ring-1 ring-inset {statusStyles[
		status ?? 'unset'
	]}"
>
	{status ?? 'no answer'}
</span>
