# <img src="web/public/icon.svg" width="32" height="32" alt=""> kalendae

An early self-hosted household calendar. Run one Nuxt application behind SWAG and keep PostgreSQL on a private network. The browser, Flutter Android client, CalDAV and private WebCal links use one HTTPS origin.

**Development preview · 0.1.0-alpha.5-dev**
Use a disposable calendar first. Read [verification and gaps](docs/status.md) before relying on reminders, storing personal data or importing a primary calendar. A real Thunderbird session, the Android APK and Docker runtime are still unverified.

[Kurzanleitung auf Deutsch](docs/quickstart-de.md) · [Approved design](docs/handoff/Approved-UI.png) · [Flutter test render](docs/screenshots/flutter.png)

## Working with Git

The repository ZIP for this preview includes the hidden .git directory and the complete local history. Extract the whole archive into a fresh directory. Keep any earlier working folder, edits, credentials and database separate. Open a terminal in the extracted kalendae directory and check the repository.

~~~bash
git status
git rev-parse --show-toplevel
git log -3 --oneline
~~~

A clean working tree produces no file lines with git status --short. The ordinary git status command reports the branch and clean state. This delivery has no configured remote. The earlier alpha.4 bundle is a historical snapshot. To inspect that version, clone it into a separate directory.

~~~bash
git clone kalendae-0.1.0-alpha.4.bundle kalendae
~~~

## Calendar display and export

On the web and Android, open **Settings** and choose a section.

- **Calendar view** lets you show ISO week numbers. The number refers to the week containing the row’s Thursday, including when Sunday appears first.
- **Weather** lets you search for a place and choose a result. The grid shows a symbol and high in °C for up to 16 days. Select a day for its low. Dates follow the selected city's time zone. Choose **Turn off** to clear the place. Each client remembers its own choice.
- **Export calendars** downloads a calendar as an iCalendar file. Sync your changes first. Exports contain the last server version and exclude trash. Android asks where to save the file.
- **Info** shows the version, server, licensing and a quick guide.

Weather is off by default. Kalendae sends only the search term and language for lookup and rounded city coordinates for a forecast through the server. It caches results in memory for up to one hour. Allow outbound HTTPS to geocoding-api.open-meteo.com and api.open-meteo.com if you enable this feature. Forecasts use [Open-Meteo](https://open-meteo.com/) data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), rounded to whole degrees with symbols derived from weather codes. Location search uses GeoNames via Open-Meteo. The free endpoint is for [non-commercial use](https://open-meteo.com/en/terms).

## Local Android testing

If the test server already accepts HTTP on your LAN, enter its full address, for example `http://192.168.1.50:3000`, and select **Allow local HTTP for testing** at sign-in. Use disposable data on an isolated network. Anyone able to intercept traffic can read the password, session token and calendars. Use HTTPS for normal operation.

If configuring a server with a private HTTP origin, set `APP_URL=http://192.168.1.50:3000` and `ALLOW_LAN_HTTP=true` on the application service, substituting your host address and port. Restart the service with that configuration. These settings do not publish ports. The laptop preview launcher stays bound to loopback. The phone needs a reachable private address. For the Android emulator, `http://10.0.2.2:3000` usually reaches the host loopback preview. Use HTTPS or localhost for the browser's offline features.

## Other preferences

Open **Settings** from the sidebar or the Android drawer. Appearance, language, week start, clock format, calendar, start hour, duration and default reminder selections stay on this device. The web app also lets you choose a startup view, maximum visible entries per day cell, weekend shading, location visibility and display time zone. Android can hide event dots.

Calendar, Agenda, Trash and Settings always use the English paths `/calendar`, `/agenda`, `/trash` and `/settings`. Changing the interface language leaves the address and browser history unchanged. Replace old German bookmarks with these paths. Bookmark any view after the initial sign-in. New timed events use the device time zone. An existing event keeps its original zone when edited.

The [selected 1B icon](web/public/icon.svg) uses a blue face and two fanned pages. Its white “21” is fixed. The same artwork appears in the browser, installed web app, Android launcher, sign-in screen and navigation drawer.

## Podman and Quadlet

For a local Podman Compose preview run `bash start-podman.sh`. For persistent rootless systemd user services use `bash start-quadlet.sh`. Use one method at a time. Both default to loopback. Review the [Podman guide](docs/podman.md) for requirements, checks, persistent storage, restart behavior and SWAG deployment.

## Try it on your computer

Use a Bash shell with Docker Compose v2, or a regular user account on Linux x86-64 with glibc, Node.js 24 and npm. In the extracted project directory, run the launcher.

~~~bash
bash start-local.sh
~~~

1. The first run downloads dependencies and builds Nuxt. The launcher prefers Docker Compose if installed. To choose a mode explicitly, use `bash start-local.sh --native` or `bash start-local.sh --docker`.
2. Wait until Nuxt is listening, then open [http://127.0.0.1:3000](http://127.0.0.1:3000) **on that computer**. Keep the same address for login and edits. The app checks the browser origin.
3. On the first visit paste the setup token printed by the launcher and choose a username and a password of at least 12 characters. Use synthetic data for this alpha. Create a test event with **New event**.
4. Use Ctrl+C to stop the server. Run the same command in the same folder to restart. Each mode keeps a separate database. Use the same mode for subsequent runs.

This starts the compiled Nuxt server and PostgreSQL on your computer. No SWAG, domain, TLS certificate or external PostgreSQL instance is needed. The web port binds to IPv4 loopback only. A phone cannot reach this address on another computer. Close any other app on port 3000 first.

The hidden `.kalendae-local` directory contains local secrets. Keep it private and retain it between runs. Native mode also keeps the PostgreSQL data there and uses loopback port 38341. Docker mode uses its own Compose project named `kalendae-local` and stores its database in the project's `database` volume. Use a single local instance per computer. Avoid switching installations in a browser profile that has unsent offline edits.

Native mode reuses the built server after the first launch. For an update, stop the old server, back up your data and extract into a clean folder. Keep the existing .kalendae-local directory with its hidden files if continuing the same test installation. Rebuild changed web source with `(cd web && npm run build)` while the server is stopped. For live editing with your own development database see the Development section.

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
- Use Settings at bottom left for theme, language, zone, app passwords, session revocation and admin account creation. Select the controls by a calendar to share it with an existing user, change its color, import/export ICS or create a private read-only link. Treat the link like a password. A VPN-only URL requires that subscribers can reach it.
- Select a day, press N to create an event, or use Ctrl/Cmd+K to search the next twelve months starting at the selected day. Swipe the phone's top panel for months and the agenda for days. The divider switches week and month. New events use the first writable calendar unless another is selected. End dates for all-day events are exclusive.
- Choose a repeat interval from the dropdown and check one or more reminders. The custom repeat option accepts iCalendar rules such as FREQ=WEEKLY;INTERVAL=2 or FREQ=MONTHLY;BYDAY=-1FR. Editing a repeating event currently changes the series. Use Trash to recover a deletion for 30 days. A late write to a deleted event does not resurrect it.
- After an initial online visit, use a browser supporting service workers, IndexedDB and Web Locks. A pending cloud marks unsent changes. Let it clear before removing app data. The local queue only survives while the browser keeps site storage. Browser reminders require permission and the app to remain open.
- In Thunderbird create a network calendar, enter your username, the base origin and the app password shown once in Settings. Test automatic discovery first. A diagnostic path is /dav/. Report client version and sanitized request paths if discovery fails. This preview supports event resources only. Create calendars through the web app.
- For the native Android build follow [mobile instructions](mobile/README.md). Sign in with the HTTPS origin and local account password. Settings and calendar administration are most complete on the web.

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
