import { defineConfig } from 'drizzle-kit';

// Only used for `drizzle-kit generate`; migrations are applied with `cf d1 migrations apply`.
export default defineConfig({
	schema: './src/lib/server/db/schema.ts',
	out: './migrations',
	dialect: 'sqlite',
	verbose: true,
	strict: true
});
