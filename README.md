# dwumc-stream-schedule

A small app for scheduling livestream volunteers. Built with Ruby on Rails 8.1, SQLite, Tailwind CSS, Hotwire, Devise and CanCanCan.

- **Anyone** can see the events list, with assigned volunteers shown as first name and last initial. No sign-in is needed.
- **Volunteers** sign in to mark when they're available (_yes_, _maybe_ or _no_), see their assignments and subscribe to a personal calendar feed. They also see every volunteer's full name, email and phone number. Notes are only for admins.
- **Admins** also manage events, volunteers, assignments and other admins. The **Scheduler** shows a month of events with everyone's availability, for assigning people in one place.
- **Not everyone has to be a volunteer.** Uncheck **Volunteer** when editing someone, such as an admin who doesn't serve. They can still sign in, but can't be scheduled and are only listed for admins. Assignments they already have are kept.
- **Accounts are by invitation.** An admin adds a volunteer and clicks **Send invitation**, which emails a link to set a password. **Create password link** shows a link instead, once, for the admin to pass on themselves. It also works as a password reset. Volunteers without an email address can still be scheduled, but can't sign in.

## Development

Development happens in a GitHub Codespace. On a fresh one, run:

```sh
bin/setup
```

It installs everything the app needs, prepares the database and starts the server. It is safe to run again. Use `bin/setup --skip-server` to skip the server, and `bin/dev` to start the server alone.

In another terminal, make yourself an admin and open the link it prints:

```sh
bin/rails "admin:create[you@example.org,Your Name]"
```

`bin/rails db:seed` adds sample volunteers and events. A new database already has them.

Development emails are written to `tmp/mails` instead of being sent.

Before pushing, run `bin/ci`. It runs the tests, RuboCop and security checks.

## Models

| Model | Purpose |
| --- | --- |
| `User` | A person, whether they are a volunteer or admin, and their sign-in details |
| `Event` | A title, a start and notes. Timed or all-day; no end is stored |
| `Availability` | A user's answer for an event. No record means no answer yet |
| `Assignment` | A user is serving at an event |
| `ScheduleEntry` | One user's availability and assignment for one event, for display |
| `CalendarFeed` | A user's assignments in iCalendar format |
| `Ability` | Who may do what (CanCanCan) |

- **All-day events** store local midnight on their date in `starts_at`, so both kinds of event sort and filter together.
- **Weekly repeats** create separate events. Editing one doesn't change the others.
- **Calendar feeds** show timed events as one hour long, because calendar apps need a length. The secret token in the link is the only credential, and **Reset link** replaces it.
- **Time zone:** Central Time, set in `config/application.rb`.

## Production

The app runs on a DigitalOcean droplet, deployed by [Hatchbox](https://hatchbox.io). Set these environment variables in Hatchbox:

| Variable | Value |
| --- | --- |
| `DATABASE_PATH` | Full path to the SQLite file, in the app's **shared** folder |
| `APP_HOST` | The site's domain, such as `stream.example.org`, used in emailed links |
| `RAILS_MASTER_KEY` | Contents of `config/master.key`, which is not in git. `SECRET_KEY_BASE` works instead |
| `POSTMARK_API_TOKEN` | Server API token from Postmark |
| `MAILER_FROM` | Sender address, verified in Postmark |

- **The database must be outside the release folder.** Each deploy gets a new one, so a database inside it would be left behind. The app won't start in production without `DATABASE_PATH`.
- Leave `DATABASE_URL` unset. It would override `DATABASE_PATH`.
- **Back up the database file.** Nothing in this app does that for you.

After the first deploy, create an admin on the server:

```sh
bin/rails "admin:create[you@example.org,Your Name]"
```

Run the same command if every admin is ever locked out. It prints a new link and doesn't depend on email.
