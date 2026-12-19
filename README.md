# Exercise App

Plan routines by day of the week and work through today's workout step by step, with timers for timed
exercises. Rails 8, SQLite, Playbook.

## Running on the NAS (UGREEN / UGOS Docker)

The image is published to Docker Hub as **`mclancy96/exercise_app`**, so there's nothing to build on the NAS.

1. **Back up your current data first.** Find your database file (`production.sqlite3`) in the folder or volume
   your current container uses, and copy it somewhere safe. `db/database_dump.sql` in this repo is also a copy of
   your routines and exercises.
2. **Create the data folder** `/volume2/docker/exercise_app` and copy your existing `production.sqlite3` into it.
   The app finds it there, keeps it as it is and only applies any new updates.
3. **Create the container** from the `mclancy96/exercise_app` image (Image → download → Create container), or paste
   `docker-compose.yml` into a new project:
   - Port: `3000` → `3000` (change the left number if 3000 is taken, for example while the old container runs)
   - Volume (read/write): `/volume2/docker/exercise_app` → `/rails/storage`
   - Environment: `TIME_ZONE` = `America/New_York` (optional; this is the default)
   - Restart policy: unless stopped
4. Stop and delete the old container once the new one shows your routines, then open `http://<nas-ip>:3000`.

**Updating:** pull the latest image and recreate the container. Your data folder is untouched.

## Users and sign-in

The first time you open the app it asks you to create the admin account. That account takes ownership of
everything already in the app, so your exercises and routines are kept. After that:

- **Admins** can add and edit exercises and manage users (Users in the top bar). They can make other users admins.
- **Everyone signed in** can view exercises, edit routines and their schedule, and run workouts. These are shared
  between all users.
- **Your account** (your name in the top bar) lets you change your own username, email and password.
- Every record keeps who created it and who last updated it.
- **Forgot your password?** emails a reset link if you set the `SMTP_*` options below. Without them the link is
  written to the container log (`docker logs exercise_app`), and an admin can set a new password from Users.

**Back up `production.sqlite3` before updating from an older version.** This release adds the user tables to your
database when the container starts. Your existing data is kept.

### Options (environment variables)

| Variable | Default | Purpose |
| --- | --- | --- |
| `TIME_ZONE` | `America/New_York` | What counts as "today" on the workout screen |
| `SECRET_KEY_BASE` | generated | Generated on first start and saved in the data folder as `secret_key_base` |
| `DATABASE_PATH` | `/rails/storage/production.sqlite3` | Where the database lives |
| `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `MAIL_FROM` | unset | Send password-reset emails (for example Gmail with an app password) |
| `RAILS_FORCE_SSL` / `RAILS_ASSUME_SSL` | `false` | Turn on if you put it behind an HTTPS proxy |

The container runs as user ID 1000, so the data folder must be writable by it. If the log says "permission denied"
or "readonly database", give the folder read/write permissions for everyone.

## Publishing the image

`.github/workflows/docker.yml` runs the tests, security scans and lint on every push and pull request. Pushes to
`master`, version tags and manual runs also publish the image. It needs two repository secrets (Settings →
Secrets and variables → Actions): `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` (a Docker Hub token with Read & Write
access). Pull requests never publish.

## Development

    bundle install
    bin/rails db:setup
    bin/dev            # or bin/rails server
    bundle exec rspec
    bin/rubocop
