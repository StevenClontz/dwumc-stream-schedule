# dwumc-stream-schedule

A small app for scheduling livestream volunteers. It runs on Cloudflare Workers and stores data in D1.

- **Stack:** SvelteKit 3 (Svelte 5, TypeScript), Tailwind CSS 4, Drizzle ORM, Cloudflare D1, and the `cf` CLI.
- **Models:** Volunteers and Events. Each volunteer can mark each event as _yes_, _maybe_ or _no_. Assignments link volunteers to events, and an event can have any number of volunteers.
- **Accounts:** each volunteer signs in with their own email and password. Accounts are invite only: nobody can register on their own.
  - **Volunteers** see only their own page, where they mark availability, see assignments and change their password.
  - **Admins** (a per-account flag) manage events, all volunteers, assignments and deletes. On a volunteer's page they can make or remove admins.
- **Invites and resets:** on a volunteer's page an admin clicks **Make invite link**, or **Make reset-password link** if the volunteer already has a password. The app shows the link once, with a ready-to-send email: subject, body, Copy buttons and an "Open in email app" link. A link works once and expires after 7 days. A reset signs the volunteer out right away. Their old password works until they set the new one. The app sends no email itself.
- **Sessions:** sign-in uses a random token in an httpOnly cookie. Only its SHA-256 is stored, in the `sessions` table. A session lasts 30 days and renews while in use. Passwords are hashed with PBKDF2-SHA256 at 100,000 iterations, the most Workers allows.
- **Calendar feeds:** each volunteer page has a private `/calendar/{token}.ics` link for the events that volunteer is assigned to. People can subscribe to it or download it. The token is random and stored per volunteer, and **Reset link** replaces it if a link leaks.

## Local development

```sh
npm install
npm run db:migrate:local   # create tables in the local D1 (.cloudflare/state)
npm run db:seed:local      # optional sample data
npm run admin:create -- you@example.org --name "Your Name"   # prints a set-password link
npm run dev
```

Open the printed link to set your password. You are then signed in as an admin.

## Changing the schema

1. Edit `src/lib/server/db/schema.ts`.
2. Run `npm run db:generate`. Drizzle writes a new SQL file to `migrations/`.
3. Run `npm run db:migrate:local`, and run `npm run db:migrate:remote` after you deploy.

## Deploying

1. Create the database: `npx cf d1 create dwumc-stream-schedule`.
2. Copy its ID into `package.json` → `config.d1DatabaseId`. That value replaces the placeholder UUID. Both `cloudflare.config.ts` and the `db:*` scripts read it from there.
3. Apply the migrations: `npm run db:migrate:local` (the local database is keyed by the ID, so it starts empty), then `npm run db:migrate:remote`.
4. Run `npm run deploy`.
5. Create the first admin:

   ```sh
   npm run admin:create -- you@example.org --name "Your Name" --remote --origin https://your.site
   ```

   This inserts the volunteer, or promotes them if the email already exists. It stores only the hash of a one-time token and prints a link to set the password. No password goes through the shell or the config. Add more admins from the app afterwards.

   Run the same command again if every admin is locked out: it restores admin access and gives a fresh link.

## Layout

| Path                                         | Purpose                                        |
| -------------------------------------------- | ---------------------------------------------- |
| `cloudflare.config.ts`                       | Worker config: the D1 binding                  |
| `src/lib/server/db/schema.ts`                | Drizzle tables and relations                   |
| `src/lib/server/scheduling.ts`               | Availability upsert, assign and unassign       |
| `src/hooks.server.ts`                        | Session check, access rules and `locals.db`    |
| `src/lib/server/auth.ts`                     | Password hashing, sessions, invite/reset links |
| `scripts/create-admin.ts`                    | Bootstrap or recover an admin account          |
| `src/routes/events`, `src/routes/volunteers` | List and detail pages, built on form actions   |

Notes:

- Worker bindings come from `import { env } from 'cloudflare:workers'`. SvelteKit 3 does not populate `platform.env`.
- Imports use `#lib/...` with explicit `.ts` extensions, because SvelteKit 3 removed `$lib`.

## Not built yet

- **Login rate limiting.** Cloudflare's rate-limiting binding could cap attempts per IP or email.
- **Self-serve password reset by email.** That needs an email provider. For now an admin makes the reset link.
