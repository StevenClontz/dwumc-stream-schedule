# dwumc-stream-schedule

A small app for scheduling livestream volunteers. It runs on Cloudflare Workers and stores data in D1.

- **Stack:** SvelteKit 3 (Svelte 5, TypeScript), Tailwind CSS 4, Drizzle ORM, Cloudflare D1, and the `cf` CLI.
- **Models:** Volunteers and Events. Each volunteer can mark each event as _yes_, _maybe_ or _no_. Assignments link volunteers to events, and an event can have any number of volunteers.
- **Access:** there is no real authentication. The shared password `MakingDisciples` is a speedbump. It is set as `APP_PASSWORD` in `cloudflare.config.ts`.

## Local development

```sh
npm install
npm run db:migrate:local   # create tables in the local D1 (.cloudflare/state)
npm run db:seed:local      # optional sample data
npm run dev
```

## Changing the schema

1. Edit `src/lib/server/db/schema.ts`.
2. Run `npm run db:generate`. Drizzle writes a new SQL file to `migrations/`.
3. Run `npm run db:migrate:local`, and run `npm run db:migrate:remote` after you deploy.

## Deploying

1. Create the database: `npx cf d1 create dwumc-stream-schedule`.
2. Copy its ID into `package.json` → `config.d1DatabaseId`. That value replaces the placeholder UUID. Both `cloudflare.config.ts` and the `db:*` scripts read it from there.
3. Apply the migrations: `npm run db:migrate:local` (the local database is keyed by the ID, so it starts empty), then `npm run db:migrate:remote`.
4. Run `npm run deploy`.

## Layout

| Path                                         | Purpose                                          |
| -------------------------------------------- | ------------------------------------------------ |
| `cloudflare.config.ts`                       | Worker config: the D1 binding and `APP_PASSWORD` |
| `src/lib/server/db/schema.ts`                | Drizzle tables and relations                     |
| `src/lib/server/scheduling.ts`               | Availability upsert, assign and unassign         |
| `src/hooks.server.ts`                        | Password gate and per-request `locals.db`        |
| `src/routes/events`, `src/routes/volunteers` | List and detail pages, built on form actions     |

Notes:

- Worker bindings come from `import { env } from 'cloudflare:workers'`. SvelteKit 3 does not populate `platform.env`.
- Imports use `#lib/...` with explicit `.ts` extensions, because SvelteKit 3 removed `$lib`.
