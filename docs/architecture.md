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

REST handlers live in `web/server/api/v1/`. Other routes, middleware and shared utilities live in `web/server/routes/`, `web/server/middleware/` and `web/server/utils/`. See tests/service.mjs for executable request examples. Never run these fixtures against a personal installation.

## Data path

1. A device records an event operation with a stable resource ID and unique operation ID. The web app stores pending operations in IndexedDB via Dexie. Flutter uses Drift and SQLite. Both overlay pending changes on the cached account snapshot.
2. POST /api/v1/events checks calendar permissions. A PostgreSQL advisory lock serializes household writes. The transaction updates the iCalendar resource and parsed fields, records a revision, keeps the previous version, updates the shared inbox and saves a receipt. A retry of the same operation returns the current resource. An edit to a deleted event fails until explicit restoration.
3. When two app edits overlap, the last accepted patch determines the overlapping fields. Clocks on the devices do not order writes. DAV clients also have HTTP preconditions. A stale conditional write returns 412.
4. Both apps use POST /api/v1/sync. Each repeatable-read page includes metadata and up to 100 changed resources by default, with a maximum of 200. A cursor combines a revision and a digest of the account and accessible calendar IDs. The server independently checks visibility for each page. Missing cursors, scope changes and revisions beyond the visible high water mark trigger a fresh snapshot. Clients stage pages in memory, prune expired Trash, and commit after the last page. GET /api/v1/state remains available. DAV uses its own journal tokens.
5. The startup plugin runs schema initialization and periodic cleanup. History and deleted content are retained for 30 days. Expired deleted rows keep identity information so a stale update cannot recreate them. Refreshing a read-only source uses the server job in web/server/services/sources.ts.

## Account activity and calendar warnings

- Migrations 5–7 add account preferences, session creation and last activity times, and security activity. Session activity refreshes at most once per five minutes. GET access returns the caller’s most recent 100 security events within 90 days. Cleanup removes older entries. Event content, passwords, tokens and addresses stay out of this log.
- The event editors check for overlapping appointments in accessible calendars on save. They use half-open time ranges and check one year of recurring appointments. The warning allows cancellation or saving. Server conflict resolution and DAV preconditions remain independent.
- Edit the shared palette, themes, spacing, shape, elevation, typography and motion tokens in `web/shared/design.json`. Run `node scripts/generate-design.mjs` to update Flutter and CSS and pass `--check` to verify them.

## Source and build decisions

- Nuxt uses Vue feature components, Pinia stores for calendar snapshots, account, sync and preferences, Vue I18n and Tailwind layouts with shared base rules, generated theme values and calendar-specific state selectors. Flutter uses ARB catalogs with generated localizations. Both ship English and German.
- The [OpenAPI document](../web/public/openapi.json) defines the REST operations. Generated TypeScript and Dart clients call the existing transports. The generated web client checks responses with Zod. Dart uses typed request and response models, with JSON at the storage and domain boundaries. The [operations guide](operations.md) describes regeneration.
- Nitro routes handle HTTP. Session cookies and request checks live in `web/server/utils/`. Feature services in `web/server/services/` own credentials, permissions, feed generation, event rules and feature-specific queries. The `web/server/database/` modules own the connection, migrations, session keys, cleanup and journal persistence. DAV retains its own XML and conditional request adapters. The [Drizzle schema](../web/server/database/schema.ts) describes the database and relations.
- Drizzle query builders handle account, calendar, preference, activity and access queries. Parameterized SQL remains for locks, journal writes, authorization predicates and other specialized queries. [Forward migrations](../web/server/database/migrations.ts) run in order under the write lock, in one transaction. Existing version receipts are preserved. A newer or incomplete history prevents startup.
- web/shared/calendar.ts handles ICS and calendar calculations for the browser and server using ical.js and Luxon. The build prepares zone definitions with web/zones.mjs. Flutter has separate date logic in mobile/lib/dates.dart. Test both against the same recurrence examples.
- web/app/repository.ts and mobile/lib/store.dart own local synchronization. web/public/sw.js caches the browser shell. Recheck shell cache versioning on every asset release. The service worker does not cache authenticated HTTP responses.
- Flutter uses the local calendar and an inexact Android notification schedule. The Android application ID is lol.soymilk.kalendae. Production signing is deliberately unconfigured. Web administration remains the broader interface.
- The [handoff](handoff/START-HERE.md) records the approved design, fixtures, later decisions and working screenshots. See [current status](status.md) for release evidence and gaps.

## REST endpoints

All entries below are relative to `/api/v1/`. Each endpoint and HTTP method has a file in `web/server/api/v1/`. The wrappers in `web/server/utils/api.ts` enforce no-store responses, request checks, authentication and error mapping. Only setup and login use public wrappers. DAV keeps a path dispatcher for PROPFIND and REPORT with XML, property and resource operations in `web/server/dav/`. Browser POSTs use JSON and the configured origin. Android sends the client header and, after login, a bearer token. The Android header alone does not grant account access. DAV uses separate app passwords. The server validates the configured origin at startup. See [security](../SECURITY.md) for private HTTP testing.

| Method and path | Behavior |
|---|---|
| GET setup, POST setup, POST login | Check setup state, create the first admin once, establish a browser or mobile session |
| GET admin, POST admin | Admin-only member list and access changes. Disabling a member revokes sessions including app passwords. |
| GET state | Repeatable-read snapshot of the account, visible calendars, retained events including Trash and up to 50 inbox changes |
| POST sync | Page through visible resources with an optional cursor and limit. Follow more until false. |
| POST preferences | Save new-event and calendar display defaults for the signed-in user |
| POST sessions | Rename one of the caller’s sessions or revoke all other web and mobile sessions |
| POST import | Parse a signed-in Android user’s ICS file for review without storing events |
| GET events, POST events | Active resources and create, update, delete or restore mutations |
| GET history?id=… | Prior resource versions for editors and owners |
| POST calendars, POST share | Create a calendar, update owner metadata, assign viewer/editor or remove a member |
| POST users, POST dismiss | Admin account creation and acknowledgment of the caller's inbox entries through a revision |
| POST subscribe, POST refresh, POST unsubscribe | Manage read-only holiday and external calendar sources |
| POST profile | Update only the authenticated account’s display name and avatar color. Migration 4 adds both fields to existing accounts. GET state includes them. |
| POST password | Verify the current account password, replace it and revoke other browser and Android sessions |
| POST passwords, POST feeds, GET access, POST revoke, POST logout | App password, per-calendar feed, membership and credential management |
| GET export?id=… | Calendar UUID, viewer access or higher, active ICS resources returned as a named attachment |
| POST weather | Authenticated location search or daily forecast, independent of event synchronization |

Use the [HTTP test](../tests/service.mjs) for example requests. Both clients preview series before queuing creates, retaining the ICS and UID. Existing UIDs in the chosen calendar, including Trash, are disabled. The browser parses locally. Android uses the system picker, accepts up to 1.5 MB and sends the file to the signed-in server for parsing. Device-only mode has no import option. A subscription, an export and an import have separate lifecycles.

## Event and client invariants

- Each resource has a stable UUID, calendar, href, UID, revision, full ICS and parsed JSON. Href and UID are unique within a calendar. The server journal supplies revisions. DAV ETags combine ID and revision. The user-specific DAV hierarchy is under `/dav/principals/` and `/dav/calendars/`. Collection sync reports changed resources and deletions using revision tokens. Query expansion is for VEVENT.
- The receipt key is the actor and operation ID. A matching replay returns the current resource even after a later edit. Never generate a fresh operation ID for a retry. The event writer preserves the previous active ICS in history and writes inbox rows for other participants. Cleanup runs at startup and hourly. After 30 days it drops old inbox/history entries and blanks expired deleted content while retaining identifiers.
- Web uses a Dexie snapshot and owner-scoped queue with Web Locks across tabs, an online listener and visible-page sync every minute. Flutter uses a server snapshot and ordered jobs, a resume hook and two-minute app timer. A persisted Android JobScheduler job runs the same queue replay in a headless Flutter engine when network access returns. It reads secure storage at runtime. The job carries no token or event data. SQLite data_version guards against overlapping writes from another connection. Background failures retain pending edits, and HTTP 408, 429, server errors and transport failures trigger backoff. Both clients retain rejected edits for retry or confirmed discard and continue with unrelated resources. Dependent edits wait with status 424. Lost calendar access strips the payload and retains a notice. Transient failures get six foreground retries with jitter before the ordinary periodic and network triggers take over. Android also uses platform backoff.
- Under New events, users can save start time, duration, reminder offsets, first weekday, week numbers and clock format to their account. Other devices receive these values at sync and apply them only on request. Appearance, weather, language and calendar visibility stay local. Browser preferences use a user-specific localStorage key. Android stores them in secure storage. Device timezone and display timezone are distinct. Dates without times use exclusive ends. Changing language keeps the English navigation paths and history stable.
- Browser export uses the response's UTF-8 filename with an ASCII fallback. Flutter validates the MIME type and passes bytes through the `kalendae/device` method channel to Kotlin. Android chooses the destination with `ACTION_CREATE_DOCUMENT`. Cancellation and write errors are separate outcomes.

### Device-only and connected edits

Flutter reserves SQLite snapshot 2 for device-only changes. Snapshot 1 and the outbox belong to the connected account. Server login switches views without uploading the local snapshot. Signing out clears the server snapshot and secure storage, including saved preferences.

Connected moves and series splits use a direct update with `expectedRev`. The client requires pending operations to finish first. A move checks editor access on both sides, writes the destination with the same UID and moves the original into Trash in one transaction. A split retains the earlier UID, allocates a new future UID and divides the recurrence count. Exclusions and detached events follow the original recurrence date. Splitting on an exception, changing the time or pattern of a series with overrides, or splitting unsupported imported rules can fail validation. Device-only moves and splits are SQLite transactions.

## Forecast data flow

Weather stays off until a place is selected. `web/app/weather.ts` and `mobile/lib/preferences.dart` call the authenticated endpoint with a city and language or a selected point. `web/server/services/weather.ts` validates the request, strips extra fields, uses fixed HTTPS destinations and refuses redirects. Search returns at most six requested matches. Forecast calls send coordinates rounded to two decimals, 16 days, automatic location timezone, daily weather code and temperature extrema. The server skips incomplete readings, rounds Celsius values and indexes symbols by the provider's civil date.

The process cache holds at most 256 entries. A result is reusable for one hour. Expiry is checked on lookup, so expired entries can remain in memory until replaced or evicted. Clients persist the selected place, not a forecast archive. Web refreshes hourly and on reconnect. Flutter throttles ordinary requests to hourly and permits earlier retries after failure. The city date is matched to the grid by date string. No event body is needed. Provider access is independent of holiday generation, external ICS imports and calendar sync.

## Web view ownership

`web/app/app.vue` coordinates routing, selection and dialogs. Components own their form drafts and report actions to their parent. The settings view selects individual panels from `web/app/features/settings`. The app provides one preferences context to those descendants. Composables group agenda queries, access management, browser notifications and calendar lookups. CalendarToolbar and AgendaList render controls and search results. The useAccountPreferences composable handles preference persistence. The repository remains responsible for snapshots and offline replay.

## Flutter view ownership

`mobile/lib/main.dart` contains startup and the Android background entry point. The app widget owns lifecycle refresh and theme selection. The planner owns selection, page controllers and collapse animation. Its model handles appointment queries, search and week layout. Grid, agenda and drawer widgets receive the data and callbacks they use. Settings pages share the serialized preference writer, while profile, export and weather panels own their transient state.

The store coordinates login, foreground refresh, background replay and user actions. The event editor delegates field validation to `events/draft.dart` and confirmation to `events/overlap_dialog.dart`. The two sync entry points share ordered replay and redaction in `data/replay.dart`. The HTTP transport and origin checks live in `mobile/lib/data/api.dart`. The Drift cache in `mobile/lib/data/cache.dart` returns ordered edits and atomically reconciles completed sequences with the new snapshot if the database version still matches. Neither foreground nor headless sync maintains a separate SQL implementation.

## Event illustrations

The 92 illustrations cover 617 English and German keywords. The first matching whole word in the event title selects a decorative thumbnail and editor banner. Matching is case-insensitive across both languages. Notes and locations are ignored. No image selection is sent to the server or written into ICS. The PWA includes the images in its client bundle and Flutter uses local assets.

Edit `web/app/event-art.json` and the corresponding WebP files under `web/app/assets/event-art/`, then run `node scripts/sync-event-art.mjs` from the repository root to update Flutter. The web tests check both catalogs and copies. [Preview the illustrations](screenshots/event-art.png).
