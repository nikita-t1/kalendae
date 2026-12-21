# Architecture of the development preview

## One origin

SWAG terminates HTTPS. It forwards the full path and method to a single Nuxt/Nitro process on port 3000. That process owns the calendar and is the only service that needs database access. Compose attaches PostgreSQL to a private network. The public origin is configured explicitly via APP_URL and can be reachable only over a VPN.

| Route | Responsibility |
| --- | --- |
| / | Nuxt client. A root PROPFIND is redirected to /dav/. |
| /api/v1/ | Local accounts, login, state, events, access control, feeds, subscriptions and recovery. |
| /.well-known/caldav | Redirect to /dav/ for discovery. |
| /dav/ | DAV principal, calendar collection and event resources. |
| /ical/&lt;secret&gt;.ics | Read-only publication of one calendar. Treat the whole URL as a credential. |
| /health | Readiness check with a database query. |

The relevant code is under web/server/routes, web/server/middleware and web/server/utils. See tests/service.mjs for executable request examples. Never run these fixtures against a personal installation.

## Data path

1. A device records an event operation with a stable resource ID and unique operation ID. The web app stores pending operations in IndexedDB via Dexie. Flutter uses Drift and SQLite. Both overlay pending changes on the cached account snapshot.
2. POST /api/v1/events checks calendar permissions. A PostgreSQL advisory lock serializes household writes. The transaction updates the iCalendar resource and parsed fields, records a revision, keeps the previous version, updates the shared inbox and saves a receipt. A retry of the same operation returns the current resource. An edit to a deleted event fails until explicit restoration.
3. When two app edits overlap, the last accepted patch determines the overlapping fields. Clocks on the devices do not order writes. DAV clients also have HTTP preconditions. A stale conditional write returns 412.
4. GET /api/v1/state reads calendars, events and inbox in a repeatable-read transaction. Clients reconcile completed operations with the refreshed snapshot locally. A calendar journal supports incremental DAV queries. REST refresh uses a full snapshot for the small household target.
5. The startup plugin runs schema initialization and periodic cleanup. History and deleted content are retained for 30 days. Expired deleted rows keep identity information so a stale update cannot recreate them. Refreshing a read-only source uses the server job in web/server/utils/sources.ts.

## Source and build decisions

- The Nuxt web UI uses Vue composition functions, refs and plain CSS to keep the state and layout in a small set of files. This alpha uses npm and committed lockfiles. Pinia, Tailwind and generated OpenAPI clients from the brief have not been introduced. The client API adapters are handwritten. Their executable examples and fixtures belong in the contract tests when the schema is published.
- The server uses Drizzle with parameterized SQL and an initial idempotent schema in web/server/utils/store.ts. Existing installations require tested, forward-only versioned migrations before schema changes. The migration markers alone do not provide an upgrade path.
- web/shared/calendar.ts handles ICS and calendar calculations for the browser and server using ical.js and Luxon. The build prepares zone definitions with web/zones.mjs. Flutter has separate date logic in mobile/lib/dates.dart. Test both against the same recurrence examples.
- web/app/repository.ts and mobile/lib/store.dart own local synchronization. web/public/sw.js caches the browser shell. Recheck shell cache versioning on every asset release. The service worker does not cache authenticated HTTP responses.
- Flutter uses the local calendar and an inexact Android notification schedule. The Android application ID is lol.soymilk.kalendae. Production signing is deliberately unconfigured. Web administration remains the broader interface.
- The approved design and fixtures are preserved in docs/handoff. Their pre-development statements describe the starting point. See [current status](status.md) for release evidence and gaps.
