# <img src="web/public/icon.svg" width="32" height="32" alt=""> kalendae

An early self-hosted household calendar. Run one Nuxt application behind SWAG and keep PostgreSQL on a private network. The browser, Flutter Android client, CalDAV and private WebCal links use one HTTPS origin.

**Development preview · 0.1.0-alpha.5-dev**
Use a disposable calendar first. Read [verification and gaps](docs/status.md) before relying on reminders, storing personal data or importing a primary calendar. The local Docker preview and Android debug build passed. A real Thunderbird session through SWAG and testing on an Android device remain open.

[Kurzanleitung auf Deutsch](docs/quickstart-de.md) · [Approved design](docs/handoff/Approved-UI.png) · [Flutter test render](docs/screenshots/flutter.png)

[Start here for the local Codex handoff](docs/handoff/START-HERE.md) · [Current desktop view](docs/screenshots/desktop.png) · [Settings](docs/screenshots/prefs.png) · [Info](docs/screenshots/info.png)

## Working with Git

The alpha.5 development handoff is a full Git bundle. It includes the six development commits from `3561db9` through `883af82` and the final documentation commit on top of `5279211`. Its main branch includes history back to the initial import. The most recent release tag remains `v0.1.0-alpha.4`.

Inside an existing checkout, confirm the project path, branch and working tree. Adjust the download path as needed. Fetching the bundle leaves your configured origin intact.

~~~bash
git rev-parse --show-toplevel
git status -sb
git remote
bundle="$HOME/Downloads/kalendae-alpha5-handoff.bundle"
git bundle verify "$bundle"
git fetch --no-tags "$bundle" refs/heads/main
git log --oneline HEAD..FETCH_HEAD
~~~

After reviewing the incoming commits, run `git merge --ff-only FETCH_HEAD` on your intended clean main branch. If you have local changes or independent commits, preserve them and review the [integration notes](docs/handoff/START-HERE.md#bring-the-history-into-an-existing-checkout). Run `git log -8 --oneline` and `(cd docs/handoff && sha256sum -c SHA256SUMS)` after import. A separate push is needed to update any remote.

To inspect the bundle independently, use `git clone -b main "$bundle" kalendae-review` from a folder where that directory does not already exist. That new clone points at the bundle. Keep the original checkout for normal development.

## Starting on Android without a server

Choose **Skip and use offline** on first launch. Create calendars and events on this device. **Settings → Connect to server** opens sign-in later. Connecting switches to the account snapshot. Device calendars stay on the phone and reappear after sign-out. Clearing app data or uninstalling removes device-only calendars.

The expanded month always shows six weeks. Swipe up on the dates for the next month or down for the previous one. Horizontal swipes also work. Swipe the lower panel horizontally to change days. **Agenda & search** includes recurring occurrences and pages by year. The pencil beside an owned calendar changes its name and color. Signed-in users can manage holiday calendars, subscriptions, other sessions and CalDAV app passwords in Settings.

## Calendar display and export

On the web, open **Settings** in the sidebar. Choose a section from the second column or the selector on smaller screens. On Android, open **Settings** in the drawer and tap a category. Use Back to return to the menu.

- **Calendar view** lets you show ISO week numbers. The number refers to the week containing the row’s Thursday, including when Sunday appears first.
- **Weather** lets you search for a place and choose a result. Select a day within the 16-day forecast to see its symbol, high and low in °C above the events. Dates follow the selected city's time zone. Choose **Turn off** to clear the place. Each client remembers its own choice.
- **Export calendars** downloads a calendar as an iCalendar file. Sync your changes first. Exports contain the last server version and exclude trash. Android asks where to save the file.
- **Info** shows the version, server, licensing and a quick guide.

Weather is off by default. Kalendae sends only the search term and language for lookup and rounded city coordinates for a forecast through the server. It caches results in memory for up to one hour. Allow outbound HTTPS to geocoding-api.open-meteo.com and api.open-meteo.com if you enable this feature. Forecasts use [Open-Meteo](https://open-meteo.com/) data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), rounded to whole degrees with symbols derived from weather codes. Location search uses GeoNames via Open-Meteo. The free endpoint is for [non-commercial use](https://open-meteo.com/en/terms).

## Local Android testing

If the test server already accepts HTTP on your LAN, enter its full address, for example `http://192.168.1.50:3000`, and select **Allow local HTTP for testing** at sign-in. Use disposable data on an isolated network. Anyone able to intercept traffic can read the password, session token and calendars. Use HTTPS for normal operation.

For a laptop preview, create the test account on loopback first. Finish pending edits and stop the launcher with Ctrl+C. Restart using the same mode (Docker or native) to keep the same database.

~~~sh
bash start-local.sh --lan
~~~

On Linux this uses the first default route's private IPv4 source address. To select a specific interface or if detection fails, pass the computer's address, for example `bash start-local.sh --docker --lan 192.168.1.50`. Both modes bind the app to the selected address on port 3000 and keep PostgreSQL private. Enter the printed Android server URL on a phone on the same LAN. Check `/health` at that address from the phone if sign-in fails. Stop and restart without `--lan` to return to loopback. Use loopback or HTTPS for the browser's offline features.

For a separately managed server, set `APP_URL` to the exact private HTTP origin and `ALLOW_LAN_HTTP=true` on the application service. These settings alone do not publish ports. For the Android emulator, `http://10.0.2.2:3000` usually reaches the host loopback preview.

## Passwords

On Android and the web, open **Settings → Profile**. Your display name and avatar color sync across devices. Clear the display name to show your username again. Your username for login and sharing stays the same.

Under **Change password**, enter the current password and confirm a new password of 12–256 characters. This requires a connection. Other web and mobile sessions are signed out. CalDAV app passwords and feed links stay active.

Forgot your password? Follow [Docker preview recovery](docs/operations.md#recover-a-forgotten-password-in-the-docker-preview) to reset it without losing calendars.

## Other preferences

Open **Settings** from the sidebar or the Android drawer. Appearance, language, week start, clock format, calendar, start hour, duration and default reminder selections stay on this device. On the web, weekday and clock choices are under Appearance & region. On Android they are under Calendar view. The web app also lets you choose a startup view, maximum visible entries per day cell, weekend shading, location visibility and display time zone. Android can hide event dots.

Calendar, Agenda, Trash and Settings always use the English paths `/calendar`, `/agenda`, `/trash` and `/settings`. Administrators can open [Administration](docs/screenshots/admin.png) at `/admin` to create, disable and re-enable members. Disabling ends their sessions. Changing the interface language leaves the address and browser history unchanged. Replace old German bookmarks with these paths. Bookmark any view after the initial sign-in. New timed events use the device time zone. An existing event keeps its original zone when edited.

The [selected 1B icon](web/public/icon.svg) uses a blue face and two fanned pages. Its white “21” is fixed. The same artwork appears in the browser, installed web app, Android launcher, sign-in screen and navigation drawer.

## Podman and Quadlet

For a local Podman Compose preview run `bash start-podman.sh`. For persistent rootless systemd user services use `bash start-quadlet.sh`. Use one method at a time. Both default to loopback. Review the [Podman guide](docs/podman.md) for requirements, checks, persistent storage, restart behavior and SWAG deployment.

## Try it on your computer

Use a Bash shell with Docker Compose v2, or a regular user account on Linux x86-64 with glibc, Node.js 24 and npm. From the repository root, run the launcher.

~~~bash
bash start-local.sh
~~~

1. The first run downloads dependencies and builds Nuxt. Restart the launcher after changing commits to rebuild the preview. Settings → Info shows the build time and short Git revision when available. The launcher prefers Docker Compose if installed. To choose a mode explicitly, use `bash start-local.sh --native` or `bash start-local.sh --docker`.
2. Wait until Nuxt is listening, then open [http://127.0.0.1:3000](http://127.0.0.1:3000) **on that computer**. Keep the same address for login and edits. The app checks the browser origin.
3. On the first visit paste the setup token printed by the launcher and choose a username and a password of at least 12 characters. Use synthetic data for this alpha. Create a test event with **New event**.
4. Use Ctrl+C to stop the server. Run the same command in the same folder to restart. Each mode keeps a separate database. Use the same mode for subsequent runs.

This starts the compiled Nuxt server and PostgreSQL on your computer. No SWAG, domain, TLS certificate or external PostgreSQL instance is needed. The web port defaults to IPv4 loopback. See [local Android testing](#local-android-testing) for LAN access. Close any other app on port 3000 first.

The hidden `.kalendae-local` directory contains local secrets. Keep it private and retain it between runs. Native mode also keeps the PostgreSQL data there and uses loopback port 38341. Docker mode uses its own Compose project named `kalendae-local` and stores its database in the project's `database` volume. Use a single local instance per computer. Avoid switching installations in a browser profile that has unsent offline edits.

Native mode reuses the built server after the first launch. Before an update, stop the server, back up the data and keep the existing `.kalendae-local` directory private. After importing changes in place, run `(cd web && npm ci --ignore-scripts && npm run build)` and restart the same launcher. A Git update alone does not refresh the server or install a new APK. For live editing with your own development database see the Development section.

## Homelab deployment with Docker Compose

This assumes an existing SWAG installation with DNS and a trusted certificate for the calendar hostname. Only SWAG publishes HTTPS. No PostgreSQL or kalendae host port is required.

1. Copy the example environment file into a fresh checkout. Generate two different random strings, for example by running the last command twice.

   ~~~sh
   umask 077
   cp .env.example .env
   openssl rand -hex 32
   ~~~

2. Set APP_URL to the complete HTTPS origin without a path. Set SWAG_NETWORK to the existing Docker network name shared with SWAG. Set DB_PASSWORD and SETUP_TOKEN to the two random values. Do not commit .env or send the token to another person.
3. Build and start the application.

   ~~~sh
   docker compose config --quiet
   docker compose up -d --build --wait
   docker compose ps
   ~~~

4. Copy [the proxy configuration](deploy/kalendae.subdomain.conf) to SWAG's mounted proxy-confs directory. Adjust server_name if the hostname does not begin with kalendae. Check for an existing overlapping virtual host. Test the Nginx configuration and reload SWAG using your normal procedure. Preserve DAV methods and use kalendae authentication on the entire origin. Do not put an HTML login redirect in front of DAV.
5. Open the origin in your browser. Use SETUP_TOKEN, a lowercase username and a password of at least 12 characters. This creates the sole initial admin and a private calendar. Remove the setup token from .env after successful setup and recreate the application service with docker compose up -d kalendae. The database keeps the existing account.
6. Verify /health responds with ready. Create a test event, reload and verify its title and duration. Try the phone-width layout and test one throwaway account before continuing.

The server initializes tables under a transaction lock. For an existing PostgreSQL server use the Node deployment below with DATABASE_URL, or adapt the app's PGHOST, PGDATABASE, PGUSER and PGPASSWORD and remove the bundled database dependency. Do not expose PostgreSQL to the public internet.

## Everyday use

- Use the plus beside My calendars to create another calendar or expand Public holidays & subscriptions. For Berlin use DE and BE. The holiday generator loads last year through two years ahead. WebCal sources refresh approximately every six hours. External feeds require public IPv4 HTTPS on port 443 without redirection. The server keeps the last successful import on failure.
- In web Settings, choose Appearance & region for language and display zone, Notifications & access for sessions, or Household for admin account creation. Select the controls by a calendar to share it with an existing user, change its color, import/export ICS or create a private read-only link. Treat the link like a password. A VPN-only URL requires that subscribers can reach it.
- Select a day, press N to create an event, or use Ctrl/Cmd+K to search the next twelve months starting at the selected day. Swipe the phone's top panel for months and the agenda for days. The divider switches week and month. New events use the first writable calendar unless another is selected. End dates for all-day events are exclusive.
- Choose a repeat interval from the dropdown and check one or more reminders. The custom repeat option accepts iCalendar rules such as FREQ=WEEKLY;INTERVAL=2 or FREQ=MONTHLY;BYDAY=-1FR. Changes apply to the whole series by default. Choose **This and future occurrences** and a later occurrence date to split a series. Use the calendar picker to move an entire event. On connected accounts both operations require a current server revision and a network connection. A move leaves the source in Trash. Use Trash to recover a deletion for 30 days. A late write to a deleted event does not resurrect it.
- After an initial online visit, use a browser supporting service workers, IndexedDB and Web Locks. A pending cloud marks unsent changes. Let it clear before removing app data. The local queue only survives while the browser keeps site storage. Browser reminders require permission and the app to remain open.
- In Thunderbird create a network calendar, enter your username, the base origin and the app password shown once under Settings → Notifications & access. Test automatic discovery first. A diagnostic path is /dav/. Report client version and sanitized request paths if discovery fails. This preview supports event resources only. Create calendars through the web app.
- For the native Android build follow [mobile instructions](mobile/README.md). Use the HTTPS origin and local account password for normal sign-in. See [local Android testing](#local-android-testing) for the private HTTP exception. Settings and calendar administration are most complete on the web.

## Development

Use Node 24, npm, a disposable PostgreSQL database and Flutter 3.50.3. Set APP_URL=http://127.0.0.1:38731, HOST=127.0.0.1, PORT=38731, DATABASE_URL and a fresh SETUP_TOKEN in the shell. Run the following in the web directory.

~~~sh
npm ci --ignore-scripts
npm run check
npm test
npm run build
npm start
~~~

For a live development server use npm run dev. Use the production build for service-worker testing. The prebuild step writes a local zone map. No data service is contacted to calculate dates at runtime.

To change the icon, edit the paths in `web/public/icon.svg`. With the [browser test dependencies](docs/operations.md) and Chromium installed, run `node tests/export-icons.mjs` from the repository root to regenerate the web PNGs, Flutter asset and Android vector. The exports are checked in, so normal builds do not need Playwright.

See [test and recovery procedures](docs/operations.md), [the source map](docs/architecture.md) and [the approved product brief](docs/handoff/Kalendae-Spec-v2.md). The brief describes the full target, including work still outstanding.

## Licensing

kalendae source is AGPL-3.0-or-later. See [LICENSE](LICENSE). Keep the source available to users when operating a modified network version. Dependencies retain their respective licenses. Holiday data comes from [date-holidays](https://github.com/commenthol/date-holidays), with underlying holiday data under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). See the package's country data for local attributions. Time-zone definitions come from [ical-timezones](https://github.com/touch4it/ical-timezones). The design mockup in docs/handoff is a reference. The Flutter preview was rendered by the widget test with synthetic data.
