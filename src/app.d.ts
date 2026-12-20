// See https://svelte.dev/docs/kit/types#app.d.ts
import type { DB } from '#lib/server/db/index.ts';
import type { Role } from '#lib/server/gate.ts';

declare global {
	namespace App {
		interface Locals {
			db: DB;
			role: Role;
			/** The volunteer this browser has picked on the "Who are you?" page. */
			me: { id: number; name: string } | null;
		}
	}
}

export {};
