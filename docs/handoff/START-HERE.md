# kalendae · handoff to the local Codex agent

**21 December 2026 · 0.1.0-alpha.5-dev · Unreleased**

The user is moving an existing household calendar project from a separate ChatGPT Work conversation to a local Codex session. Continue from the existing repository. The web app, Android client, API, database code, deployment files and tests are already present. The last confirmed tag is `v0.1.0-alpha.4`. Six alpha.5 commits follow it through `883af82`, followed by the documentation commit containing this handoff. No alpha.5 tag or signed release was made.

## First five minutes

1. Verify the actual checkout. The intended Linux desktop project is `~/Projects/kalendae` in the user's home directory. The old Work session used a separate scratch checkout named `kalendae-app`. That checkout had no remote. The user's terminal showed `main`, `origin/main`, `release/alpha4` and `v0.1.0-alpha.4` together at `5279211`. That was the last observed state, so inspect it again.
2. Say where edits will land. Being able to write a file in a sandbox did not prove access to the desktop clone. The user already configured the desktop folder. Do not make them redo that setup without evidence. A project name shared by two conversations does not guarantee shared files.
3. Inspect changes and branches before editing. Keep the existing remote and all local work. Remote names are sufficient for the first check. Never print an embedded credential. A local commit, a bundle download, a merge into the user's clone and a push are separate actions.
4. Read [AGENTS.md](../../AGENTS.md), [status](../status.md), [architecture](../architecture.md), the [product specification](Kalendae-Spec-v2.md) and [acceptance plan](Verification.md). Use the [README](../../README.md) for running the project and the [changelog](../../CHANGELOG.md) for history.
5. The latest request was to preserve context and send one final documentation commit with the bundle. This is a continuation guide. The user has not authorized a live deployment, a push, a release or a particular next feature.

~~~bash
cd "$HOME/Projects/kalendae"
pwd -P
git rev-parse --show-toplevel
git status -sb
git remote
git log -9 --decorate --oneline
git branch --show-current
~~~

### Bring the history into an existing checkout

The full `kalendae-alpha5-handoff.bundle` includes the old history. It replaces the need to import the earlier incremental `kalendae-alpha5.bundle`. The latter stops at `883af82`. If already imported, the new bundle adds just the documentation commit. If still at alpha.4, it adds seven commits. Git can also clone the full bundle offline. Do not replace an existing checkout or configure the bundle as its permanent origin.

Run the following checks inside the intended repository. Adjust the download path if necessary. The first block leaves the working tree unchanged.

~~~bash
bundle="$HOME/Downloads/kalendae-alpha5-handoff.bundle"
git bundle verify "$bundle"
git bundle list-heads "$bundle" refs/heads/main
git fetch --no-tags "$bundle" refs/heads/main
git log --oneline HEAD..FETCH_HEAD
git diff --stat HEAD...FETCH_HEAD
git status -sb
~~~

If the current branch is the intended clean `main` and the fetched tip is the desired descendant, fast-forward immediately after that fetch. A later fetch can change `FETCH_HEAD`. If history has diverged, compare both sides with `git log --left-right --oneline HEAD...FETCH_HEAD` and coordinate how to integrate. Never discard work to make the import succeed.

~~~bash
git merge --ff-only FETCH_HEAD
git log -8 --oneline
git merge-base --is-ancestor 883af82 HEAD
git status -sb
(cd docs/handoff && sha256sum -c SHA256SUMS)
~~~

The source handoff contains no database, dependencies, deployed services, device credentials, APK or production signing key. A rebuild and actual installation are separate tasks. Updating the Git checkout alone leaves an already running server and installed APK unchanged.

## Why this project exists

One person and a partner want a private calendar they can host themselves, with their own accounts and explicit sharing. The target is an AMD64 home server behind SWAG, often reached through WireGuard. Both should be able to work offline for days. Keep the server the authority for cross-device state. The browser, a separate native Flutter client and Thunderbird should ultimately interoperate on the same events. Avoid a mandatory second calendar server, hosted sign-in, tracking, remote fonts or Google services.

The day-to-day interface matters as much as the protocols. Start from the month and the selected day's agenda. Keep empty days selectable. Let people swipe between days without changing the displayed month unnecessarily. Keep event creation fast, reminder and recurrence choices easy to read, and pending edits visible. Calendar visibility is independent of permission. Avoid forcing users to resolve ordinary overlapping edits by hand. Preserve recovery history.

## Decisions from the conversation

| User request or choice | Current behavior and where to look |
|---|---|
| Calendar week on web and Android | Settings → Calendar view → Show ISO week numbers. Off by default. Label rows Wk or KW in both month and collapsed week. Web looks up the row's fourth day, which falls in the same ISO week as Thursday for both supported starts. Dart computes the Thursday in UTC from civil components. Check a Sunday-first row at New Year. |
| Test APK on a local HTTP server | The user already runs a test server via an IP and port. Its exact address and launch method are unknown. Android has an explicit local HTTP checkbox. The server has a separate environment option. See the LAN section below before proposing proxy or firewall changes. |
| Reduce web margins and padding | Retain a compact, familiar calendar. The user found excessive whitespace artificial. Keep readable body text and usable targets. The rail, header, grid, gaps, agenda cards and settings use tighter spacing. Avoid introducing a dashboard, promotional copy or oversized tiles. |
| Separate settings menus | Desktop has a second navigation column with one active panel. Smaller web viewports use a selector. Android uses a menu and separate routes with Back. Administration stays on the web. |
| Info page like Elk | Show the selected mark, short description, version, server, license and help. Web adds build time. Android includes account and a license viewer. Do not invent sponsor logos, social links or a public source URL. |
| Export calendars | Use the authenticated per-calendar .ics endpoint for each readable calendar. It sends saved, non-deleted resources. Sync first. The web filename uses the calendar name. Android requests bytes and invokes the system document picker. This differs from a revocable live subscription. |
| Weather for each day | Selection is optional per device. Search for a city or postal code and select a result. Grid shows symbol and high. Day detail adds low. Forecast covers up to 16 local dates. No historical archive or weather for arbitrary future months. |

The choice of Open-Meteo, Celsius, city-level search, private IPv4 scope and development suffix were implementation decisions. The user requested the capabilities and did not prescribe these particular defaults. Revisit them if real use reveals a problem.

### Visual references and language

The user supplied examples from Anchor, Yamtrack, Memos and Stump for compact settings navigation and from Elk for Info. The common ideas were a persistent main rail, a clearly selected secondary category, grouped fields, short descriptions and compact metadata rows. They were examples of organization. Keep kalendae's identity. The original conversation's five third-party screenshots are not included. The following captures show the actual implementation with synthetic data.

| Reference | What to compare |
|---|---|
| [Original approved illustration](Approved-UI.png) and [tokens](design-tokens.json) | Overall composition, color roles and characteristic split view. Later density and typography decisions take precedence. |
| [Desktop calendar](../screenshots/desktop.png) and [narrow web](../screenshots/phone.png) | Normal month, compact rail, selected date and three appointments. |
| [Weeks and weather](../screenshots/week-weather.png) and [collapsed phone week](../screenshots/week-phone.png) | Simulated forecast for Berlin, week gutter and the synced offline test event. |
| [German settings](../screenshots/prefs.png), [phone settings](../screenshots/prefs-phone.png) and [Info](../screenshots/info.png) | Real panel navigation, title scale and metadata. Loopback address and build time belong to this test. |
| [Flutter widget render](../screenshots/flutter.png) | Independent Android layout with a pending event. A Linux widget render cannot verify a launcher, hardware or OS dialogs. |

- Keep the wordmark lowercase **kalendae**, sans-serif headings and Lucide controls. The 1B calendar icon was selected and implemented at alpha.4. The outlined **21** is intentional and static. The older [proposal sheet](../icon-options.png) is historical. The source of truth is [icon.svg](../../web/public/icon.svg). Regenerate all derivatives with [the icon script](../../tests/export-icons.mjs) when changing it.
- Primary indigo is `#3F51B5`, accent orange is `#FF9800`. Preserve the pale desktop rail in light mode, white selected date on the indigo phone calendar, colored event dots and orange add button. Support system, light, dark and AMOLED. Calendar colors vary. The desktop grid and agenda are separate scrolling areas.
- Current web headings measure 22 px on desktop, 18 px on phones and 16 px in settings panels. The split view activates at 860 px and below. Settings switch to a selector at 1060 px and below. Check long German labels and large text. Preserve English URLs `/calendar`, `/agenda`, `/trash`, `/settings` across language changes and offline reloads. Panels are local state within Settings.
- Web shortcuts include N for creation and Ctrl/Cmd+K for search. The web agenda searches a year from the selected date. Android search and Trash use sheets. Swipe the upper area to navigate months, the lower area for days and use the divider for the collapsed week. Android supports long press on dates. Check empty days and year boundaries.
- New timed events use the device zone. The web display zone is a separate choice. Keep the event's original zone on ordinary timed edits. Do not restore the former fixed Berlin default. Dates without times have exclusive ends. The Berlin timezone in the example data and deployment defaults does not determine every new event's zone.

## Code map for the next change

| Concern | Files relative to the repository root |
|---|---|
| Browser layout, bilingual labels, settings, editor, keyboard, gestures, reminders | `web/app/app.vue`, `style.css`, `ReminderList.vue` in the same folder |
| Browser cache, durable pending writes, retries, shell | `web/app/repository.ts`, `web/public/sw.js`, `web/nuxt.config.ts` |
| Shared iCalendar parsing, editing, occurrence expansion, zone preparation | `web/shared/calendar.ts`, `web/zones.mjs` |
| Startup, transactions, access and account logic | `web/server/plugins/start.ts`, `web/server/utils/store.ts`, `origin.ts` |
| REST, DAV, secret feeds and discovery | `web/server/routes/api/v1/[...path].ts`, `web/server/routes/dav/`, `web/server/routes/ical/[file].get.ts`, `web/server/middleware/discovery.ts` |
| Writes, source refresh, weather | `web/server/utils/events.ts`, `sources.ts`, `weather.ts` and browser `web/app/weather.ts` |
| Flutter screens and local state | `mobile/lib/main.dart`, `preferences.dart`, `editor.dart`, `store.dart`, `dates.dart`, `reminders.dart` |
| Native document save and device timezone | `mobile/android/app/src/main/kotlin/lol/soymilk/kalendae/MainActivity.kt`, `mobile/android/app/src/main/AndroidManifest.xml` |
| Runtime and checks | Root launchers and Compose files, `deploy/`, `.github/workflows/checks.yml`, `web/tests/`, `tests/`, `mobile/test/` |

The server is Nuxt 4/Nitro on Node 24, with a client-rendered Vue app, plain CSS, handwritten adapters, Drizzle SQL and PostgreSQL. Flutter uses Dart, Drift/SQLite and the device method channel. The [architecture notes](../architecture.md) list the actual routes, data flow and implementation differences from the brief. Pinia, Tailwind, generated OpenAPI clients, paged REST sync and a separate notification worker are outside the current implementation.

### Data integrity to preserve

- A resource ID, iCalendar UID, DAV href, revision and retry operation ID serve distinct purposes. A series and detached exceptions travel together. New app events use a UUID-based UID. Validate edits against the old ICS. Do not flatten a series into independent appointments at export.
- A transaction-scoped PostgreSQL advisory lock serializes writers. Server acceptance order controls overlapping app fields. Both editors submit changed fields. A replay uses the same operation ID. A stale conditional DAV write must fail with 412. Restore creates a fresh revision. Keep tombstones so a delayed update cannot recreate a deleted event.
- The web stores a snapshot and queue in IndexedDB and uses Web Locks. Android uses a snapshot and ordered jobs in SQLite plus secure storage for the token and URL. REST refresh uses complete authorized snapshots. DAV has collection tokens. Preserve surviving local intent on refresh and after network failure.
- Known risk areas include lost access, server restore, validation failures, queue replay and a device changing accounts. Clients can drop rejected work after a deletion or revoked access. Browser validation conflicts can hold later operations for the same event. Mobile validation failures can stop the queue. No automatic server restore epoch exists. Never clear storage to fix sync without first protecting pending changes.
- The editor affects the whole series. Single-instance and future-only edits, calendar moves and full exception parity remain open. The user has not selected a recurrence design. Test master and override edits, omitted originals, UID continuity, retention and DAV visibility together.
- The desktop service worker caches shell assets and English navigation paths. Review cache versioning on shell changes. Private API responses must stay out of the service worker cache. The IndexedDB snapshot still contains readable private data.

### LAN and deployment

The real test server address was never supplied. Use placeholders only. Android accepts a trusted HTTPS origin normally. For isolated tests enter a complete origin such as `http://192.168.1.50:3000` and tick **Allow local HTTP for testing**. Public HTTP, hostnames over HTTP, embedded credentials, subpaths, queries and fragments are outside the supported test path. Android accepts literal private IPv4 and loopback. A physical phone's loopback points back to the phone.

On the server, `ALLOW_LAN_HTTP=true` permits configuring `APP_URL` with a private IPv4 HTTP origin. Set the exact origin. Changing this variable does not publish ports. The default local launchers bind loopback. Check routing, the existing listener and port mapping before changing anything. Do not expose PostgreSQL. A user who already has a reachable server may only need the new app. Weather requires the updated server. Use disposable credentials because HTTP exposes credentials and calendar contents. The Android manifest permits cleartext and the application enforces address validation. Review new network clients against that boundary.

For normal service use one HTTPS origin behind SWAG, PostgreSQL 17 on private networking, and one app listener. Keep Docker, Podman Compose, Quadlet and the native test launcher distinct. They use different state. Preserve database volumes, private configuration, and any pending client edits. See [Podman](../podman.md), [operations](../operations.md), [Android](../../mobile/README.md) and [security](../../SECURITY.md).

### External data and device boundaries

- Weather requests go to authenticated `POST /api/v1/weather`. The server uses fixed Open-Meteo HTTPS hosts. City lookup includes language. Forecast requests round coordinates to two decimals, use the location's timezone and Celsius, and exclude account and event fields. The provider can see requests and server IP. There is no GPS permission or mandatory API key. Server memory caches up to 256 results with a one-hour reuse window. Client forecasts live in memory. Selecting a city persists its name and coordinates. Turning it off disables future scheduled lookups for that selection.
- Downloading `.ics` is a one-time copy of server data. Web import skips UIDs already seen in the selected calendar. The revocable read-only feed URL is a secret. Revocation cannot retract downloaded copies. External read-only subscriptions have their own HTTPS restrictions. The LAN option does not relax these.
- The browser needs permission and an open app for its notification logic. Flutter uses local inexact alarms, a ten-minute snooze action and a finite schedule. Neither guarantees delivery. Android background sync after termination, timezone changes, reboot behavior and secure storage require device testing. No mandatory external push service.

## Evidence, remaining work and priorities

The [status record](../status.md) distinguishes actual results from goals. [Verification](Verification.md) maps the original acceptance IDs and new alpha.5 cases to evidence. The [operations guide](../operations.md) gives test order. Use an empty disposable database with loopback-only test listeners. Run the server seed before restart and live Flutter tests, then browser tests last. The browser changes the seed. Never run these scripts against the user's active test installation without establishing that it is disposable.

The following order is suggested if the user asks where to resume.

1. **Verify local state and Android build.** Compare Git paths, branches and history. Check Flutter, the Android SDK platform, Java, Gradle and adb locally. The previous workspace could run Dart and Flutter tests but had no usable Android platform. Build a debug APK and verify install, 1B launcher masking, local HTTP with the user's actual IP and port, HTTPS, logout, reconnect and the system save picker. Do not claim a native pass based on Linux tests.
2. **Verify the new features with real dependencies.** Check live weather with explicit test location, failure and retry, data attribution, same-name cities, negative temperatures, missing readings, small screens and Sunday-first year boundaries. Exercise export, cancel, storage errors, Unicode filenames and reimport to a disposable calendar. Check actual event contents including alarms, zones and exceptions.
3. **Prove interoperability.** Use disposable containers with PostgreSQL 17 and a real SWAG proxy. Use a fresh Thunderbird profile and an app password, starting with the base URL. Confirm discovery, edits in both directions, denied writes, permission removal, deletion and recovery. Confirm backup restoration with clients isolated. A direct HTTP protocol test alone cannot establish that the real client works.
4. **Before a wider release**, review recurrence scope, data loss on rejected edits, device reminders, offline access revocation, source availability, restore behavior, upgrades, accessibility, translation coverage, dependency licenses and privacy. See the original release gates. Avoid starting unrequested feature work during an import.

### History for review

| Commit | Significance |
|---|---|
| `5279211` | alpha.4 baseline with selected 1B branding |
| `3561db9` | Android and server private HTTP controls and redirect policy |
| `7ddbc21` | Authenticated weather lookup and forecast backend |
| `d7b4de5` | Compact web layout, menus, week column, export, weather and Info |
| `608ec2d` | Android menus, ISO weeks, weather, Info and native export path |
| `46bd41a` | Named downloads and additional forecast and phone tests |
| `883af82` | Initial alpha.5 notes and evidence |

The commit containing this file updates documentation and screenshots only. Use `git log -1 -- docs/handoff/START-HERE.md` to identify it at import. See [sample agenda](fixtures/agenda.json), [recurrence input](fixtures/recurrence.ics), [expected outcomes](fixtures/expected.json) and the [manifest](SHA256SUMS). The full Git history remains the source for older changes.
