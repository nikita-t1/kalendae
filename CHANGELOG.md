# Changelog

## 0.1.0-alpha.5-dev · Unreleased

- Grouped settings into a secondary desktop menu, narrow-screen selector and Android subpages. Added Info with the 1B artwork, version, license and help. Reduced web margins, calendar gaps and agenda card padding.
- Added optional ISO week labels to both month and week views, including Sunday-first and year-boundary cases.
- Added opt-in city search and daily forecasts on both clients. The server handles authenticated Open-Meteo lookups and caches responses in memory. Forecast tests use simulated data.
- Added Settings → Export calendars for one-time downloads of readable server calendars. Web downloads use calendar names. Android uses a native document picker that still needs a device run.
- Added explicit local HTTP testing on private IPv4 addresses with redirects disabled in Android. The server accepts a private HTTP APP_URL when ALLOW_LAN_HTTP is true. The Docker and native previews default to loopback. Use `bash start-local.sh --lan` to bind port 3000 to one private address for a phone test.
- Added [a complete handoff](docs/handoff/START-HERE.md), current UI captures, updated English and German guidance and a [verification matrix](docs/handoff/Verification.md).
- Built and verified the Android debug APK locally after handoff. Device checks and the alpha.5 release remain open.

## 0.1.0-alpha.4 · 21 December 2026

- Applied the selected 1B icon to the Android launcher, Flutter sign-in screen and drawer, browser tab, web interface, notifications and installable web app.
- Added offline icon checks and separate padding for circular launcher masks. The calendar interface retains its indigo and orange theme.

## 0.1.0-alpha.3 · 21 December 2026

- Kept browser routes in English across all display languages, including after offline navigation. Update translated bookmarks to /calendar, /agenda, /trash or /settings.
- Reduced web and Android heading sizes, including the selected date, settings, app bar and event titles.
- Replaced the icon proposal sheet with ten date-focused options A–J. The 1B selection followed in alpha.4.
- Included the Git checkout in the repository ZIP.

## 0.1.0-alpha.2 · 21 December 2026

- Applied lowercase branding, sans-serif headings and Lucide controls.
- Added separate settings screens, localized browser routes and offline reload support for each section.
- Added device-local event defaults, recurring event presets and multiple reminder checkboxes. Previous recurrence rules and nonstandard reminder times remain editable.
- Added local and proxy options for Podman Compose and rootless Quadlet. See [the Podman guide](docs/podman.md).
- Added mobile settings and editor tests and expanded browser coverage. See [verification](docs/status.md).

## 0.1.0-alpha.1 · 21 December 2026

First local development preview.

- Added a single-origin Nuxt application, PostgreSQL event storage, local accounts, private calendars and household sharing.
- Added a browser calendar and a Flutter Android client with month and agenda views, day navigation, offline queues and pending indicators.
- Added event history, Trash, recurring events, reminders, shared updates, regional holidays and read-only subscriptions.
- Added a CalDAV event handler, revocable app passwords and per-calendar WebCal links.
- Included Docker Compose, a SWAG example, tests, a CI definition and operating instructions.

The [verification report](docs/status.md) lists the unrun deployment, device and Thunderbird checks. This is a source preview.
