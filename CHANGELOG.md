# Changelog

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
