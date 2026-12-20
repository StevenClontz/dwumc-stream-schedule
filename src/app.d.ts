// See https://svelte.dev/docs/kit/types#app.d.ts
import type { DB } from '#lib/server/db/index.ts';
import type { Role } from '#lib/server/auth.ts';

declare global {
	namespace App {
		interface Locals {
			db: DB;
			role: Role;
			/** The signed-in volunteer; null only on public pages (login, set-password, calendar). */
			me: { id: number; name: string } | null;
		}
	}
}

export {};
