# Kalendae • Implementation specification v2.0

**21 December 2026 · Product targets and implementation notes for 0.1.0-alpha.5-dev**

Read [the local agent handoff](START-HERE.md) before using this specification. This document preserves the intended v1 requirements, including work still open. The [architecture](../architecture.md) describes the running code. [Status](../status.md) and [verification](Verification.md) separate evidence from acceptance criteria.

## Implementation decisions since the original brief

| Area | In the current tree | Still to prove or build |
|---|---|---|
| Server | Nuxt 4, Nitro, Node 24, PostgreSQL, Drizzle SQL, one origin, one readiness route | Exercise the target PostgreSQL 17 deployment with SWAG, migrations and restore |
| Browser | Client-rendered Vue, CSS, Dexie, Web Locks, service worker, English routes in both locales | Broader offline, keyboard, accessibility and installed-PWA tests |
| Android | Flutter, Drift/SQLite, secure storage, Kotlin timezone and document APIs, inexact notifications | Compile, install, verify on hardware and check background behavior |
| Sync | Full authorized REST state and replayable event operations, separate incremental DAV tokens | Paged REST sync, restore detection and better rejected-change recovery |
| Editing | Whole-series edits, imported exceptions, Trash and web history | Single and future scope, moving calendars, full recurrence parity |
| Settings | On-device defaults, optional ISO weeks, weather, exports and Info | Cross-device preferences, complete translation and release source links |
| Exchange | VEVENT DAV subset, per-calendar links, imports, authenticated downloads and read-only sources | Thunderbird through SWAG, full import review and richer feed scopes |

### Additional alpha.5 requirements

- Show optional ISO weeks on month and collapsed week grids, including when Sunday starts a row. The Thursday determines the ISO week. The week gutter must leave events and day selection usable.
- Support an explicit Android test login on a private IPv4 address with a port. Use trusted HTTPS for ordinary operation. See [network boundaries](../../SECURITY.md).
- Keep web controls compact and group settings by category. Follow the [current screens](START-HERE.md#visual-references-and-language) for density and typography. Preserve the 1B artwork with fixed outlined 21, lowercase wordmark, stable English paths and the light rail.
- Provide Info with identity, version, license and help. Export each authorized calendar from the server with its original iCalendar data, excluding Trash. Android uses a document picker.
- Weather is opt-in. Show location-local daily highs in the calendar and high/low in the day panel. Handle unavailable data without disabling the calendar. No mandatory external service for ordinary calendar operations.

## Release outcome

Deliver a self-hosted calendar with independent Flutter Android and Nuxt web clients. The same events must be editable from both clients and Thunderbird. A person with only the service URL and a local account can set up either Kalendae client. Calendar data belongs to this installation. Design for an individual and a partner sharing selected calendars.

| Decision | Required outcome |
|---|---|
| Server | Nuxt with Nitro and TypeScript serves the UI, sync, authentication, feeds and DAV on one port. PostgreSQL holds server data. Dart is mobile-only. |
| Connectivity | Android and the installed web app support offline use after initial setup, including edits that survive a restart. WireGuard availability is never assumed. |
| Interoperability | Native Thunderbird discovery and two-way event edits, revocable WebCal links, ICS imports, exports and external subscriptions are in v1. |
| Calendar behavior | Month plus selected day is the default. Swiping the agenda horizontally changes day. Regions, holidays, reminders and recovery ship in v1. |
| Collaboration | Local accounts, private calendars, viewer/editor access, quiet conflict handling and shared-event notifications. |
| Visual direction | Indigo #3F51B5 and orange #FF9800. Preserve desktop and Android layouts below. Only calendar category colors vary independently. |
| Delivery | Source, documented AMD64 Compose deployment, tested Android build, installable web app and a verification record. |

These requirements supersede earlier drafts. Implementation defaults may be refined if recorded. The operator owns the production hostname, signing credentials and publication decisions.

## 1. Product and execution contract

One person runs Kalendae on an AMD64 home server behind SWAG and normally uses WireGuard. A partner can join with an independent login. Either can work for days offline. A person should be able to create a recurring event on a train, reboot the phone, get the reminder, reconnect and edit that same series in Thunderbird. No mandatory second calendar server, cloud account, Google Play Services, trackers or remote fonts.

Maintain the existing layout. Preserve unrelated work, run real tests and record evidence in [status](../status.md). Use disposable data. Keep signing, publishing and live deployment separate from development.

| Path | Current responsibility |
|---|---|
| web/app | Vue components, CSS, notifications, settings, forecast and offline UI |
| web/server | Nitro routes, auth, DAV, publications, periodic jobs and schema initialization |
| web/shared | Shared event schema, ICS editing and recurrence |
| mobile | Flutter Android app, local storage and Kotlin system integrations |
| docs/handoff | Design reference, working brief, fixtures and acceptance criteria |
| deploy | SWAG example, native test dependencies and Quadlet templates |
| tests | HTTP interoperability, Playwright, icons and Podman configuration checks |

OpenAPI generation, additional indexes and versioned migrations remain future engineering work. The original framework suggestions do not require replacing the current Vue, CSS or state management code.

Root deliverables include Dockerfile, compose.yaml, .env.example, README, LICENSE, CONTRIBUTING, SECURITY, changelog and CI. Use AGPL-3.0-or-later as project default, include the license text, link users to the corresponding build source in About and audit dependency and asset licenses. Target F-Droid buildability. Never imply store acceptance. Keep application ID and production signing configuration stable and documented before public release.

## 2. Interfaces and deployment

One configurable HTTPS origin, for example https://kalendae.soymilk.lol. Users enter just that origin in Android and Thunderbird. The domain is an example, never hardcode it. SWAG terminates TLS and forwards every path and method to kalendae:3000. Use a single Node process entry point for the application. No separate DAV host, port, path routing at the proxy, Dart server or external DAV dependency.

| Public path | Expected behavior |
|---|---|
| / | Responsive installable application, including deep links |
| /api/v1/ | JSON accounts, calendars, events, state, access, sources and weather. Export returns iCalendar. Preferences stay on the device. |
| /.well-known/caldav | Standards-compatible same-origin discovery redirect to /dav/ |
| /dav/ | Authenticated principal, calendar collections and iCalendar objects |
| /ical/{opaque-token}.ics | Revocable read-only subscription over HTTPS, also offer a webcal link |
| /health | Current database readiness query. Separate liveness and readiness routes remain a target. |

Use two Compose services. Build web assets and the Nitro Node entry point in a multi-stage build. Run non-root. Attach only the application to the existing external SWAG network and a private database network. PostgreSQL has a persistent volume and no host port. Keep application egress for authorized external subscriptions. Use health checks, bounded DB reconnects, a migration lock, schema readiness, graceful shutdown and restart policies. Offer an optional localhost-only development port. Pin the database major and document its correct volume path. Allow externally managed PostgreSQL.

Document APP_URL, proxy network name, trusted proxy addresses, DB credentials, session secrets, bootstrap token, time zone, retention and refresh intervals. Supply safe sample values with secret generation instructions. Reject missing production secrets. Use separate database connection fields or URL-encode credentials. No secrets in browser runtime config, logs or image layers. Configure trusted forwarded headers, preserve Host, Authorization, Depth, If-Match, If-None-Match, Destination and nonstandard methods. Validate generated links against APP_URL. Verify redirects never expose internal hosts. SWAG must not intercept DAV with an HTML login. Redact feed secrets at both logging layers. Keep the VPN-only setup viable. Explain that subscribers outside the network cannot reach a private URL.

Provide tested install, upgrade, backup and restore procedures including pg_dump, keys needed to decrypt stored credentials, a fresh-volume restore drill and post-restore sync reset. Never instruct the operator to destroy the current volume as an upgrade step.

## 3. Visual implementation

### Shared design contract

![Approved desktop and Android layout](Approved-UI.png)

Use #3F51B5 for primary controls and the Android month panel. Use #FF9800 for the mobile add action and restrained desktop accents. Share semantic names between CSS variables and Flutter ColorScheme. Do not sample compressed artwork to derive brand values. Use white text on indigo and dark ink on orange. Keep labels and accessible names alongside category colors. Use high-contrast variants for tiny icons and focus indicators. Target WCAG AA text contrast and 48 dp phone tap areas.

Offer System, Light, Dark and AMOLED modes. System follows device appearance. Preserve hierarchy and brand in every mode. Use near-black surfaces for Dark and true black main surfaces for AMOLED. Avoid bright pastel panels in dark mode by adapting their backgrounds and foregrounds together. Calendar visibility and calendar colors remain independent of appearance. Keep the two brand colors fixed. Current preferences live on the device. Account-level sync with a device override remains a future goal.

### Desktop web

At 1440 × 900 the compact layout gives roughly 223 px to the collapsible rail and 317 px to the agenda, leaving the center flexible. Adjust widths for localization. Use a cool near-white canvas, pale lavender rail, white active navigation, fine separators and restrained shadows. Use lowercase kalendae and compact sans-serif headings with Lucide controls. Use original locally bundled assets. Set New event in indigo with white text, desktop date selection in indigo, and restrained orange accents. Use the fixed 1B mark. The sidebar stays light in light mode.

- Rail order is brand, indigo New event with N hint, Calendar, Agenda, Trash, My calendars with add, colored visibility toggles, sync status, collapse and profile/settings. Visibility is per-user. Toggling never deletes a calendar.
- Header has month arrows, Today, event search with Ctrl/Cmd+K and View. Use real controls with focus and hover. Disable bare-letter shortcuts in inputs. Escape dismisses overlays and returns focus.
- Center is a single rounded white seven-column grid. Use real dates, configurable first weekday, four to six rows, muted adjacent dates, selected circle, separate today marker, slim event chips and a keyboard-operable overflow count. Clicking an overflow opens that day. Selecting a neighboring date changes the month. Always keep the day panel synchronized.
- Right side shows the selected date and a scrollable stack of lightly tinted cards. Show title, local time range, calendar name, optional location, recurrence and pending state. Blue ruled, mint wave and peach plain are example treatments. Subtle patterns may be disabled. Never encode status by color alone. No events shows a concise empty message and Create event for this date.
- At tablet widths collapse the rail and keep a usable day panel. When seven columns become cramped switch to mobile split view. Test at 360, 390, 768, 1024, 1440 and 1920 CSS pixels, zoom and long German labels. Keep desktop keyboard focus visible, contrast accessible, motion reducible and layouts stable while loading.

### Android and narrow screens

Follow the right side of the combined reference. Start with a full-width indigo month panel occupying roughly half the phone, white dates, small colored dots, selected white circle with indigo numerals and a compact agenda. Use a white light-mode agenda surface with modest top corners and a drag handle. Event rows have aligned time, a short calendar-colored bar and title. Keep a floating orange add button with a dark plus clear of the last row. Show a clock-cloud and Pending sync beneath each unsent event. Reuse these gestures in the narrow web app.

1. Open at today. Tap a date to show exactly that day. Empty dates remain selected and swipeable. Horizontal agenda swipe moves one calendar day, including month and year boundaries. Provide arrows as an alternative. Vertical scroll stays within that day's agenda.
2. Horizontal month swipe moves one month. Preserve day number when possible and clamp short months. Drag divider to collapse to the selected week and expand. Avoid conflicts with vertical list scroll. Today returns to local today. Long press a date or press add to prefill it.
3. Support independent calendar colors, system/light/dark/AMOLED themes, density, date and time formats, ISO week numbers, first weekday, default calendar, duration, reminders, region and time zone. English and German from day one. Extract strings, pluralize, localize accessible date descriptions and test font scaling. Persist personal preferences across sessions, leaving device appearance overridable.
4. Implement a searchable Agenda list as well as mandatory split view. Offer only working views. Extra week, year and timeline layouts can wait.

Use a development-only fixture for Monday 21 December 2026 with Work • Team call 09:00–09:30, Personal • Lunch with Sam 13:00–14:00, Together • Climbing 18:30–20:00. Mark Climbing pending only in offline test state. Never seed production with sample user data. Calendar dates and actual calendar colors take precedence over illustration details.

### Required screens beyond the illustration

| Screen | Behavior |
|---|---|
| Setup and sign-in | Bootstrap only when permitted. Mobile uses trusted HTTPS by default and offers explicit private IPv4 HTTP for tests. Web defaults to the current origin. Explain server, authentication and offline errors separately. |
| Event detail and editor | Desktop dialog or side sheet, phone full-screen editor. Save, Cancel and Delete remain reachable. Confirm discard of a changed draft. Select a recurrence scope before applying edits. Read-only events clearly explain their source. |
| Calendar management | Create, rename, color, choose default, toggle visibility and manage roles. Show sharing and feed grants separately. Require confirmation for destructive calendar changes. |
| Search and agenda | Search local data promptly. Open results at their occurrence date. Retain the query on return. Include loading, empty, unavailable and pending states. |
| Settings | Account, devices, app passwords, appearance, locale, region, holidays, reminders, snooze, subscriptions, import/export, sync status, help and About. Admin tools appear only for admins. |
| Recovery | Trash, undo, retained versions and explicit Restore. Avoid forced merge dialogs. Filter by current access. |

## 4. Identity and sharing

- Initialize through a one-time operator setup secret. Serialize bootstrap so exactly one first account becomes admin, then disable public registration atomically. Admin creates subsequent users. Include a documented local operator recovery command. No mandatory email server.
- Use maintained password hashing and session libraries, Argon2id, throttled login and recovery, secure HTTP-only same-site browser cookies, CSRF defenses, and revocable rotating mobile credentials stored in Android secure storage. Provide separate revocable app passwords shown once for DAV over TLS. Store token digests and support device logout. Never forward credentials across origins.
- Create one private calendar per new account. Owner manages membership, deletion, feeds and permissions. Editor reads and modifies events. Viewer reads only. Admin handles accounts without automatic access to other calendars. Enforce this in one service for REST, DAV, search, trash, history, exports and notifications. Document that a server operator with database access remains trusted.
- On membership removal invalidate access immediately on the server. Tell offline devices to purge revoked data upon next contact. Cancel alarms, cached search results and queued notifications. Do not claim remote erasure while disconnected. Do not leak calendar names in error text.

## 5. Calendar model and editing

The table below describes the target model. The current schema stores resources with parsed data and ICS, journal rows, history, receipts, shares, sources, feed digests and inbox entries. Occurrences are expanded on demand. Reminder offsets travel with event data. There is no separate per-user alarm store or guaranteed delivery queue.

Use the same domain service for every write, including Thunderbird. Design migrations before building views. Use UUIDs suitable for offline creation, explicit foreign keys, transactional uniqueness, UTC audit timestamps and indexes based on measured queries.

| Entity group | Key invariants |
|---|---|
| Users, sessions, app credentials, settings | Unique normalized login, revocation timestamps, locale and zone |
| Calendars, memberships, visibility | Owner, type, color, DAV slug, role, immutable ID and revision |
| Calendar resources | Unique href and UID per calendar, stable identity, complete series, strong ETag, revision, deleted state |
| Instances and exceptions | Original recurrence identity, excluded or moved occurrence, bounded rebuildable index |
| User reminders | Per-user alarm offsets, snooze state and occurrence identity |
| Change journal, receipts, history | Ordered durable cursors, idempotency keys, prior versions, actor and operation |
| Subscription sources and feed grants | Refresh state, protected source URL, token digest, scope and revocation |
| Notification outbox | Deduplicated delivery per recipient, device, change or occurrence |

Maintain one authoritative representation for each calendar resource. Keep a lossless iCalendar representation or preserve unmodeled properties alongside validated fields. Derive search and occurrence indexes transactionally. Never let REST and DAV diverge. Store one master and its detached exceptions together for DAV, never export a flattened calendar as the source of truth.

Event editor includes writable calendar, title, notes, safe URL, location with explicit map launch, start/end, all-day, multi-day, zone, recurrence, multiple reminders, duplicate, move, delete and restore. Validate end after start, show clear localized errors and retain drafts on failure. Duplication generates a fresh UID. Moves require access to both calendars and journal both sides. Search title, notes and location offline. Allow date filters, visibility filters and navigation to a result.

### Time and recurrence

- Keep date-only values as local dates with exclusive end. A one-day holiday on December 25 ends on December 26. Never convert it to midnight UTC. Timed events preserve local wall time, zone identifier and correct instant. Handle imported UTC, floating times and VTIMEZONE definitions deliberately. Use half-open ranges for days and overlap checks.
- Support daily, weekly, multiple weekdays, every N weeks, monthly ordinal weekdays, last Friday, yearly, COUNT, UNTIL, RDATE, EXDATE and RECURRENCE-ID. Use maintained parsers and identical fixtures across Dart and TypeScript. Keep the original recurrence ID when moving an occurrence. Preserve unsupported valid constructs on round trip or warn before a destructive edit.
- Support this instance, this and future, and entire series. For future changes use a tested range representation or split transactionally at the selected recurrence, preserving past events and remapping future exceptions and counts. Keep all projections bounded by requested interval, occurrence count and CPU time. Do not materialize infinity.
- Test Berlin weekly 09:00 across both daylight changes, non-existent and ambiguous wall times, leap day, month end on the 31st, overnight overlaps, moved exceptions crossing a query boundary, holiday dates in distant zones and a single cancelled occurrence. Document gap/fold policy.

### Trash and history

Soft-delete immediately. Hide from active REST lists, feeds and DAV and publish a deletion change. Offer Undo and Trash with title, calendar, deletion date, recovery deadline and Restore. Default retention for trash and earlier versions is 30 days, configurable. Allow explicit restoration only with current permission. Restore emits a new revision and reschedules alarms. Handle UID reuse without overwriting a different event. Keep deletion markers or expire sync cursors safely beyond trash lifetime. Prevent old offline saves from recreating deleted events after cleanup.

## 6. REST and offline synchronization

Current clients use handwritten adapters. See the [implemented route map](../architecture.md#rest-endpoints) for calls supported today. The following table is a future contract outline relative to /api/v1. Publish OpenAPI with schemas and error examples before generating clients.

| Group | Operations |
|---|---|
| setup, auth, devices, app-passwords | Bootstrap, login, refresh, logout, revoke |
| users, me, preferences | Admin create/disable, own settings |
| calendars, calendars/{id}/members | List, create, update, permissions, remove |
| events, events/{id}, occurrences | CRUD, range, scoped series edits, move, duplicate |
| trash, events/{id}/restore, versions | List, restore and recover prior versions |
| sync/bootstrap, sync/pull, sync/push | Snapshot, paginated changes, durable mutations |
| imports, exports, subscriptions, holidays, feeds | Preview, apply, refresh, select region, issue and revoke |
| notifications | Preferences, device subscriptions, read state |

Current POST /api/v1/events update shape with illustrative identifiers. Reuse opId only when retrying the same operation. The numbered list below retains the longer-term sync goals.

~~~json
{
  "opId": "a9b1825d-76a8-4991-a5b1-d54e4b7c4611",
  "id": "ca7e0374-f083-43fc-9038-cabfdc39a403",
  "calendarId": "59d8f8c7-1558-4645-9ab8-7f6da110702e",
  "kind": "update",
  "changes": { "title": "Climbing at 7" }
}
~~~

1. After first login download authorized calendars, full series definitions, exceptions, settings and a consistent snapshot cursor. Support paged snapshots without skipping intervening changes. Local data must support uncached future dates offline. Keep a local search index. Use Drift/SQLite on Android and Dexie/IndexedDB on web. Cache versioned PWA shell assets and offline navigation. Never globally cache private API responses. Scope data by origin and account.
2. On Save commit local event, durable outbox operation and pending status atomically before confirming success. Update reminders locally. Keep a visible per-event cloud-clock label, overall pending count, last success, manual retry and actionable failure state. Preserve queued changes across restart, login renewal and application migrations. Warn before destructive local sign-out with unsent work.
3. Sync after save, on resume, reconnect and manual request, with bounded backoff and jitter. Reachability of Kalendae matters more than a network flag. Serialize writers per account, including multiple browser tabs. Replay dependent operations in order. Pull changes without clobbering unsent local intent. Reapply pending operations over refreshed server state.
4. Authenticate and authorize each operation. In one transaction record receipt keyed by actor and opId, mutate resource, increment revision, preserve history, update ETag, append journal entry and queue notifications. Return canonical result and revision. Retry of an acknowledged operation must never duplicate or reapply an edit. Return explicit per-operation outcomes, even on partial batch success. Clear only the matching pending operation after durable acknowledgment.
5. Guarantee cursor ordering across concurrent commits. For this household scale a locked transactional counter is sufficient. A plain sequence allocated before commit can skip a late commit. Paginate in stable order. Advance a local cursor only when its page commits locally. Expired cursor or restored database epoch triggers a fresh snapshot preserving queued work. Membership changes refresh or invalidate affected scopes.
6. Keep conflicts quiet. For overlapping valid app edits the last server-accepted write wins, independent of handset clocks. Apply changed fields only, treating coupled time and recurrence fields as units. Preserve prior versions. A late offline edit can replace newer work. Show history on demand without prompting users to merge. Delete wins against stale updates. Archive recoverable rejected content only for still-authorized users. Never silently report a failed permission or validation check as synced.
7. Respect DAV HTTP preconditions separately. Never silently overwrite a failed If-Match. Return the correct status so Thunderbird can refetch. Third-party UI behavior is outside Kalendae's control.

## 7. Thunderbird and calendar exchange

Prove discovery through the real reverse proxy early. Use a maintained, license-compatible DAV implementation if it fits the single-listener requirement. Verify Node/Nitro routing of DAV verbs with actual HTTP requests before committing to a library. If necessary mount a DAV handler before ordinary Nuxt route matching on the same Node listener. Never send DAV requests to the SPA fallback.

- Implement discovery, OPTIONS, authenticated principals, current-user-principal, calendar-home-set, Depth 0/1 PROPFIND, correct DAV namespaces, href encoding, display name, privilege and component reports, and per-calendar discovery. Honor collection trailing slashes. Use proper 207 Multi-Status and individual property statuses. Scope v1 to VEVENT. Reject unsupported scheduling and task features honestly.
- Implement calendar-query with correct time-range recurrence matching, calendar-multiget, sync-collection with invalid-token recovery, GET/HEAD, conditional PUT and DELETE. Support collection creation and metadata changes where permitted. Verify supported features against CalDAV compliance requirements before advertising capabilities. Return strong stable ETags for unchanged bytes, new ETags after REST edits, 412 on failed conditions, 401 with challenge for missing credentials and appropriate failure for denied writes.
- Bound request bodies, XML depth and recurrence work. Disable external XML entities. Enforce calendar ownership, resource UID uniqueness and safe path handling. Preserve unknown properties, accents, escaped text, line folding by octets, CRLF, multiple alarms, recurrence exceptions and relevant zones.
- Run a clean Thunderbird profile using only the base domain and an app password. Record version and steps. Verify private, shared and read-only discovery, create from Thunderbird, edit in browser, move one recurring instance on phone, refresh Thunderbird, delete from Thunderbird, restore from Trash, revoke credential and verify denied access. Include proxy-level automated tests and sanitized evidence. If base URL discovery fails, diagnose redirects and authentication and also document the direct DAV URL. Do not count manual URL entry as passing discovery.
- Provide per-calendar revocable read-only ICS links and combined feeds with explicit scope, optional expiration and busy-only mode. Busy feeds strip titles, notes, locations, participants, alarms and identifying metadata. Recheck access on each fetch. Serve text/calendar with cache validators. Clearly label links as secrets. Copy HTTPS and webcal variants. Revoke without changing other links.
- Local .ics import has preview, calendar choice, duplicate detection by UID and recurrence ID, skip/update choice and summary of invalid records. Preserve exceptions. Export interoperable .ics. Test reimport without duplicates.
- Support external read-only subscriptions. Normalize webcal to HTTPS. Protect the homelab from server-side request forgery. Validate resolved addresses including IPv6 at connection time, forbid private, loopback, link-local and metadata destinations by default, revalidate redirects and cap time, bytes and expansion. Keep last good data on failed refresh. Use validators, configurable intervals, manual refresh and last error. Never execute imported URLs or alarms automatically.
- Public holidays are a required offline calendar. Offer country and subdivision choice with Germany and Bundesländer covered first, plus a documented path to other regions. Verify the data source, license, attribution, regional exceptions and year coverage. Cache dates locally and show supported years. Keep public holidays independent of language. Prevent duplicate overlapping national and local dates.

## 8. Notifications

Schedule multiple Android reminders locally from stored events, including offline creation, recurring instances and user-defined snooze. Use supported Android alarm APIs, notification channels and runtime permission flows. Rebuild future schedules on reboot, clock or zone change and edits. Cancel obsolete alarms on deletion or revocation. Test denied permissions and inexact alarm fallback. Use background work for eventual sync. Keep Android free of mandatory Google services.

Provide opt-in browser notifications with permission requested from a user action, capability detection, deduplication and in-app fallback. For background delivery offer optional standards-based Web Push with service worker and protected subscriptions. Explain browser push service dependencies and that closed/offline delivery cannot be guaranteed. Never require external push to operate the calendar. Show shared-calendar changes to other authorized members via a durable inbox and best-effort notifications after sync. Suppress self-notifications, avoid sensitive lock-screen details by default and deduplicate retries.

## 9. Milestones and release evidence

These are release criteria. Several milestones have partial evidence. Consult the [acceptance matrix](Verification.md) before marking any milestone complete.

| Order | Working result | Required evidence |
|---|---|---|
| 1 | Compose, PostgreSQL, migration, bootstrap and single listener | Clean start, two concurrent setup attempts, restart persistence, DAV verbs through SWAG |
| 2 | Shared domain model and calendar API | Real database tests, time fixtures, generated client, cross-user denial |
| 3 | Thin end-to-end Thunderbird slice | Base URL discovery and round-trip of one event through the same DB |
| 4 | Responsive Nuxt PWA and sharing | Playwright desktop and mobile captures, offline reload, permission changes, German and dark mode |
| 5 | Android app and synchronization | Installable test APK, gesture tests, airplane mode and reboot, two-client convergence |
| 6 | Complete recurrence, DAV, feeds, holidays, history and reminders | Interoperability matrix, subscription refresh tests, real alert logs and trash restoration |
| 7 | Release preparation | Backup restoration, upgrade test, documented builds, dependency audit and limitations |

### Nonnegotiable regression journeys

- Simulate a lost acknowledgment after commit. Replay twice. One event, one journal change, one notification. Change a device clock by 48 hours and repeat offline edits. Server ordering still determines the final value.
- Edit the same title from two disconnected clients. Reconnect in reverse order. Both settle without a merge dialog. Recover the previous title from history. Delete an event while another device is offline, then replay an old edit. It stays deleted.
- Revoke a partner's access during an offline session. Confirm fresh requests fail, local data disappears on sync, alarms are removed and feed permissions are checked. Test administrator access to an unrelated calendar is denied.
- Test no-event days, six-row months, Dec 31 to Jan 1, daylight changes, long titles, ten events in one cell and a 200% zoom browser. No inaccessible actions or hidden unsent changes.
- Start from airplane mode after prior use. Open, search, add, edit and delete. Kill and reopen, snooze a reminder, reconnect and verify the same result in browser and Thunderbird. Repeat the offline CRUD journey in the installed PWA.
- Restore backup to isolated fresh infrastructure. Verify owner, partner, recurring exception, feed revocation and no skipped changes when an old client reconnects.

Run lint, type checks, migration tests, backend integration tests, browser tests, flutter analyze, flutter test and Android builds in CI. Provide exact working commands in README. Supply sample SWAG config, user guides in English and German, screenshots, release artifacts or reproducible local build instructions and a truthful pass/fail/unrun matrix. Never commit generated secrets or production data.

Defer widgets, email invitations, task lists, attachments, contact birthday sync, external two-way CalDAV client support and native Android calendar mirroring. Avoid dead controls for deferred features.

## 10. Primary references to verify during implementation

- [Nuxt server routes](https://nuxt.com/docs/4.x/directory-structure/server) and [Node deployment](https://nuxt.com/docs/4.x/getting-started/deployment)
- [iCalendar](https://www.rfc-editor.org/rfc/rfc5545), [WebDAV](https://www.rfc-editor.org/rfc/rfc4918), [CalDAV](https://www.rfc-editor.org/rfc/rfc4791), [discovery](https://www.rfc-editor.org/rfc/rfc6764) and [collection synchronization](https://www.rfc-editor.org/rfc/rfc6578)
- [Thunderbird network calendars](https://support.mozilla.org/en-US/kb/creating-new-calendars)
- [Android alarms](https://developer.android.com/develop/background-work/services/alarms/schedule), [browser Push API](https://developer.mozilla.org/en-US/docs/Web/API/Push_API) and [OWASP feed request safeguards](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html)
