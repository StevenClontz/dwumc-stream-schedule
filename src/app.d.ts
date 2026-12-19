// See https://svelte.dev/docs/kit/types#app.d.ts
import type { DB } from '#lib/server/db/index.ts';

declare global {
	namespace App {
		interface Locals {
			db: DB;
		}
	}
}

export {};
