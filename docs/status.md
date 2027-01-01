# kalendae · 0.1.0-alpha.5-dev

**1 January 2027 · Unreleased**. The last release tag is `v0.1.0-alpha.4`.

For the current [roadmap review](acceptance.md), see [Priority 1 and 2 verification](#priority-1-and-2-verification). Earlier entries describe their respective builds.

## Account password changes and recovery

Based on `eda9ea2` with the password changes. Web type check, unit tests and Docker production build passed. On a disposable loopback PostgreSQL 17 project, the HTTP suite passed including unauthenticated, wrong-password and short-password rejection, session revocation, old login rejection and new login success. The restart health probe needed a retry. The recovery script initially used incorrect module paths. After correcting the working directory to `/app/.output/server`, a test copy targeting only the disposable project reset a test account and the new login retrieved its existing event.

Flutter analysis passed. After correcting the widget test to tap the submit button, ten host tests passed including mismatch handling. The optional live Flutter case was skipped. Debug APK build and signature verification passed. Browser interaction and physical phone tests remain open.

## Android debug build

21 December 2026 on Fedora 44 x86-64. The Android source is unchanged between handoff `602012d` and launcher commit `30609ec`. Flutter 3.50.3 (Dart 3.14.3), Android Studio JDK 25.0.4.1, Gradle 9.5.0, Android build tools 36.0.0, NDK 28.2.13676358 and CMake 3.22.1.

- `flutter doctor -v` passed the Android toolchain check after installation of the command-line tools. Chrome and Linux desktop checks still reported missing components. The host tests used a temporary `libsqlite3.so` link to the system `libsqlite3.so.0`.
- `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub` and `flutter build apk --debug --no-pub` passed. The optional live test was run separately with `TEST_CALENDAR_URL` as described below.
- `apksigner verify --verbose` and `zipalign -c 4` passed. `aapt dump badging` reported a debuggable `lol.soymilk.kalendae` version `0.1.0-alpha.5-dev`, code 5, minimum API 24, target API 36, for arm64-v8a, armeabi-v7a and x86_64. The local APK is ignored by Git.
- No Android device or emulator was connected. Installation, launcher masking, LAN and HTTPS login on a phone, secure storage, native file saving, notifications and reboot behavior remain unverified. No release signing or publication.

## Local LAN preview verification

Fedora 44 x86-64, based on handoff `602012d` with the launcher changes. All services used separate disposable data. The existing installation was left stopped.

- Passed `bash tests/local.sh` with Docker Compose 5.8.0. Checked loopback defaults, private IPv4 selection, invalid address rejection, the rendered application origin and PostgreSQL isolation.
- Passed Docker Compose with PostgreSQL 17. On loopback, `node tests/service.mjs` and `node tests/service.mjs restart` passed. The first restart probe hit a connection reset. A fresh run with readiness retries passed. On an empty separate stack, the host reached `/health` on the selected LAN address only. The test copy used a distinct Compose project name and detached mode.
- Passed `npm run check`, `npm test` (5/5) and `npm run build` after adding the omitted recurrence fixtures to the disposable source copy. Node 24.11.0 produced npm engine warnings for packages requesting 24.15.0 or later in the 24.x line. Native preview startup and shutdown passed in both modes. The host reached `/health` on the expected interface and PostgreSQL 19 stayed on loopback.
- Passed Flutter analysis, ten host tests and the separately enabled live API case against the loopback Compose server. Verified offline replay and calendar export with mock secure storage. Physical phone access and native OS behavior still need a device check. No browser, SWAG or Thunderbird rerun in this pass.

## Handoff verification through `883af82`

Linux x86-64, Node 24.24.0, installed dependencies, local production build, fresh disposable PostgreSQL 19 on IPv4 loopback, Chromium and Flutter host tests. This run used synthetic accounts and no live household data.

| Result | Check and scope |
|---|---|
| Passed | In web, `npm run check`, `npm test` (5/5) and `npm run build`. Coverage includes ICS, DST, LAN origin policy, forecast shape, missing readings, rounding, upstream parameters and caching. |
| Passed | `node tests/service.mjs`, restart of Node with the same database, then `node tests/service.mjs restart`. Bootstrap, accounts, sharing and denial, receipt replay, overlapping edits, history, deletion, feeds, holidays, conditional DAV, change reports and restart persistence. |
| Passed | `flutter test --no-pub test/service_test.dart` with TEST_CALENDAR_URL on loopback. Explicit HTTP sign-in using mock secure storage, authenticated calendar export content, offline edit and later sync through the actual API. |
| Passed | Chromium ran a temporary copy of `tests/browser.mjs` with three extra screenshot calls. Checked offline close/reopen, reconnect, shell icons, localized routes and history, event defaults, Info, named download, ISO week rows and narrow week view. The simulated offline request error was expected. |
| Passed | In mobile, `flutter analyze --no-pub` and `flutter test --no-pub` with RENDER_PREVIEW. Ten local tests passed. The one live case skips by default and was run separately above. Checks include SQLite replay, DST, empty day, login artwork, nested settings, editor, HTTP allowlist, week boundaries, stored forecast selection and small phone layout. |
| Blocked previously | `flutter build apk --debug --no-pub` reported no usable Android SDK. Command-line tools alone were present. The handoff rerun covered Flutter host tests only. No APK, device, launcher, native storage dialog, real LAN or Android notification pass. |
| Simulated | Provider and UI tests used substitute forecasts. No live geocoder or forecast verification. A sample Berlin forecast appears in the screenshots. |
| Open | PostgreSQL 17 in containers, SWAG, systemd user services, real Thunderbird, hosted CI, installed-PWA coverage, backup restoration, migration, access and dependency audits. Older configuration checks below are historical. |

[Desktop](screenshots/desktop.png) · [Phone web](screenshots/phone.png) · [Weeks and weather](screenshots/week-weather.png) · [Collapsed week](screenshots/week-phone.png) · [German settings](screenshots/prefs.png) · [Narrow settings](screenshots/prefs-phone.png) · [Info](screenshots/info.png) · [Flutter widget](screenshots/flutter.png)

## What is still incomplete

- Series edits affect the entire series. Single-instance and future-only edits, cross-calendar moves, unusual recurrence rules and full import conflict review need further work. Validate preserved exceptions before relying on imports.
- Full-state REST synchronization fits a household. Large archives, post-restore rollback detection, paged recovery and better rejected-edit handling remain open. Local offline data can be lost when storage is cleared or evicted. Inaccessible or deleted resources can cause a pending change to be discarded with a warning.
- DAV is a VEVENT subset. Read-only publication is per calendar. Combined, expiring and busy-only links remain future work. Device-local preferences are separate on each client. Calendar and account administration stay primarily on the web.
- Android now uses the device zone for new timed events. Browser reminders require an open app and permission. Web Push and guaranteed background delivery are absent. Review [security](../SECURITY.md) before using personal data.

For next steps see the [agent handoff](handoff/START-HERE.md), [acceptance plan](handoff/Verification.md) and [runbook](operations.md). The dated sections below describe prior builds. Current behavior and limits are summarized above.

## Earlier verification report for v0.1.0-alpha.4

21 December 2026 · Tested source bcdc6bd on Linux x86-64 with disposable data

- The selected [1B icon](../web/public/icon.svg) uses a fixed date and outlined numerals. Chromium rendered the SVG and corresponding Android path data identically. The artwork fit the circular masks after adjusting the launcher padding. These were simulated mask checks.
- In `web`, `npm run check`, `npm test` and `npm run build` passed. The PostgreSQL HTTP suite and restart check passed. `node tests/browser.mjs` verified sign-in, offline icon decoding, desktop and phone layouts, offline edits and reconnect.
- In `mobile`, `flutter analyze --no-pub` and seven local tests passed, including the bundled sign-in icon and drawer. The separate live API sync test also passed. XML structure and launcher resource references were checked locally.
- `flutter build apk --debug --no-pub` stopped because this workspace lacks the Android SDK platform. Verify the APK and launcher on an Android device. The earlier unverified deployment and Thunderbird checks still apply.

## Earlier verification report for v0.1.0-alpha.3

21 December 2026 · Use test data

- Browser checks passed at desktop and phone widths. Changing the display language from English to German kept both the address and history length unchanged. Navigation, Back, Forward and offline reloads used the English paths. The test switched back to English while offline.
- The Nuxt type check, calendar tests, production build and PostgreSQL HTTP tests passed. Chromium checked the 22px desktop title, 16px settings section title and 18px phone title. Body font sizes are unchanged.
- Flutter analysis, six local tests and the separate API synchronization test passed. The [updated render](screenshots/flutter.png) comes from a widget test. An installable Android build and device checks are still outstanding.
- The [new icon sheet](icon-options.png) uses A–J. The 1B artwork was selected in the following build.
- Earlier limitations on running Docker, Podman, SWAG, Android and Thunderbird in this environment still apply.

## Earlier verification report for v0.1.0-alpha.2

21 December 2026 · Use test data

| Area | Verification |
| --- | --- |
| Nuxt and persistence | Type checking, two calendar tests, the production build and the HTTP integration suite passed. Rechecked authentication, history, sharing, privacy, DAV round trips, subscriptions and restart persistence against disposable PostgreSQL. |
| Web interface | Chromium exercised desktop and phone layouts. The browser switched to German, retained defaults after a reload and navigated Back and Forward. Trash and Settings reopened while offline. A weekly event saved offline with two reminders arrived on the server in Europe/Berlin with its 45-minute duration. The editor displayed the saved selections on reopen. |
| Android client | Flutter analysis and six local tests passed. A separate seventh test passed against the live local API. The new editor test simulated an Android device in Asia/Tokyo and a notification permission response. The settings route opened and closed. The Flutter render includes the new Lucide controls. Android platform builds and notification delivery remain unverified. |
| Podman Compose | podman-compose 1.6.0 parsed both configurations. Automated assertions checked origin, password wiring, loopback-only publication, SWAG network selection and database isolation. |
| Quadlet | The Podman 5.4.2 user generator produced service definitions for both network modes, including a health-gated PostgreSQL service, a persistent volume and dependencies. |
| Open checks | No functioning container runtime, systemd user session, Android SDK platform or Thunderbird profile was available here. Test actual container startup, proxy discovery and on-device time zone handling before depending on them. |

The settings and editor changes supersede the older Berlin default and raw repeat input. The original delivery record follows for context.

## Earlier verification report for v0.1.0-alpha.1

21 December 2026 · Local development preview · Use disposable data

The web app ran against PostgreSQL. Flutter widgets and client synchronization ran in a Linux test process. The Android package and the proxy deployment still need independent validation. No real calendar, production server, store or external Git host was used.

### What passed locally in alpha.1

| Area | Evidence from this build |
| --- | --- |
| Source integrity | All eight input files passed the handoff SHA-256 manifest. The web build, Flutter tests and server round trip also ran from a fresh checkout of 359de32. Additional widget and sync tests ran in the working tree after that checkout. |
| Web | On Linux x86-64 with Node 24.24.0, npm ci --ignore-scripts, npm run check, npm test and npm run build passed. Two fixture tests cover Berlin wall time, a daylight-saving transition, an excluded and a moved occurrence, an all-day event, export and alarms. The production server ran from a separate copy of the build output. |
| Data and privacy | tests/service.mjs against real, disposable PostgreSQL 19 on loopback. Setup once, login, a retried write, two accounts, private and shared visibility, viewer write denial, editor updates, membership removal, notifications, stale update rejection, Trash restoration and a Node restart passed. |
| Overlapping edits | Two users changed the title. Replaying the first edit twice left the second revision in place, sent no extra notification and preserved a recoverable earlier title. Restoring it retained the event UID. |
| Interoperability | HTTP discovery redirect, PROPFIND, GET, PUT, ETag rejection with 412, calendar-query, calendar-multiget, incremental sync-collection, deletion report and password revocation passed. A change via DAV was visible through REST and the secret ICS link. Revoking the link denied subsequent access. |
| Holidays | Berlin holidays were generated, write protection was enforced, and refresh and unsubscribe passed. Other subdivisions and external internet feeds need separate tests. |
| Browser | Chromium with Playwright, 1440 × 900 and 390 × 844. Selected-day agenda and empty date checked. Created an event offline, closed the tab, reopened the app offline, saw the pending entry, reconnected and verified the event through the API. The expected network error during disconnection was visible in the console. |
| Flutter | Flutter 3.50.3 analysis passed. Four local tests cover DST, SQLite queue persistence, swiping an empty day, and a populated agenda with a pending marker. A separate fifth test ran against the local production server, replayed an offline edit in a new store and verified the saved change. The default suite skips this live test without TEST_CALENDAR_URL. |
| Packaging | Compose 2.39.4 accepted docker compose config --quiet with disposable environment values. This checks configuration only. |

The [Flutter render](screenshots/flutter.png) comes from the widget test. The [approved artwork](handoff/Approved-UI.png) is the design target. To regenerate the widget image, set RENDER_PREVIEW to a writable PNG path and FLUTTER_ROOT to the SDK root, then run flutter test test/render_test.dart inside mobile. The test uses the local date.

### Blocked or unrun in alpha.1

| Check | Result and next action |
| --- | --- |
| APK | Blocked. Android command-line tools were present but the SDK platform was unavailable. The Android bundle build could not complete. Automatic approval review rejected an SDK setup check over a cloud metadata endpoint. Build the debug APK on a provisioned Android runner before device tests. |
| Android behavior | No emulator or physical device run. Verify foreground and background sync, process death, offline launch, secure storage, alarm permissions, snooze, reboot, timezone changes and notification delivery. Confirm the application ID before signing. |
| Container and proxy | No Docker daemon or SWAG instance here. Build the image, start Compose with PostgreSQL 17, and test the single hostname and TLS discovery through the proxy. The CI definition is included and has not run on a hosted runner. |
| Thunderbird | Direct protocol requests passed. No Thunderbird profile was available. Confirm base-origin discovery, permissions and edits on real clients, including recurring events. |
| Operations and quality | Upgrade and restore drills, security and license audits, accessibility at 200% zoom, language and theme coverage, installed PWA behavior outside Chromium and long offline sessions remain open. No signed release or F-Droid submission. |

### Historical limits in alpha.1

- REST clients fetch full authorized snapshots. Large archives, automatic detection of database rollback and paged recovery are outstanding. Keep unsent changes on the originating device. A browser can evict local storage. A rejected edit to a deleted or inaccessible event can be discarded with a warning.
- The editor changes the entire recurring series. Existing exceptions are handled in selected cases. Editing a single occurrence or all future occurrences, moving events between calendars and full parity for unusual recurrence rules remain open. Always test imports on a copy.
- DAV covers a subset of VEVENT behavior. Create and rename calendars on the web. Combined, expiring and busy-only public feeds, full import conflict review and full DAV compliance remain open.
- The original Berlin default was superseded by device-zone creation in alpha.2. Browser notifications require an open app and permission. Web Push and guaranteed background delivery are absent. Shared changes appear after synchronization.
- Account and calendar administration is primarily on the web. Some messages remain English. Uploaded data, upstream subscription URLs and cached calendars require trusted devices and private storage. Review [security notes](../SECURITY.md) before testing.

See [operations](operations.md) for reproduction steps and [architecture](architecture.md) for the implementation decisions. The next release gate is an isolated Compose and SWAG installation with a real Thunderbird profile, plus an Android build and offline device run.


## Historical local launcher follow-up after alpha.1

A separate local preview launcher was added after the alpha tag. On Linux x86-64 with Node 24, a fresh source copy installed dependencies, built Nuxt and started PostgreSQL on loopback. A Chromium run created an administrator and an event. After terminating both services, a second run signed in again and loaded the same event. Both shutdowns stopped PostgreSQL. The test deliberately supplied an invalid inherited DATABASE_URL to confirm that the launcher used its own database. The native preview pins the npm-distributed PostgreSQL 19.0.0-beta.20 package for local testing only.

The additional standalone Compose file passed configuration validation with Docker Compose 2.39.4. No Docker daemon was available for a runtime test. Neither mode publishes to a homelab or registers a public URL.

## LAN browser login after alpha.5 handoff

Based on 2c99aba. Web type check and five unit tests passed. A disposable Docker production build on loopback passed the HTTP service tests and tests/lan-browser.mjs in Chromium. The latter disabled Web Locks and randomUUID to simulate LAN HTTP, verified sign-in and reload, then simulated a reset database with a stale snapshot. The localhost navigation redirect also passed. Actual Firefox LAN and simultaneous tab tests remain open.

## Android navigation and motion

Based on 923d87f. Flutter 3.50.3 analysis and ten host tests passed, including a partial month drag, day paging, drawer navigation and event editing with 48 logical pixels of simulated bottom padding. A missing calendar color in the offline test prompted a shared color fallback. The optional live Flutter case was skipped. Debug APK build and apksigner verification passed. Reviewed synthetic [drawer](screenshots/android-drawer.png) and [editor](screenshots/android-editor.png) renders. Physical device frame pacing, keyboard and Android gesture or three-button navigation remain unverified.

## Interactive Android agenda panel

Based on 055d070. The focused calendar suite passed all four cases, including bidirectional drag tracking, animated settling, cancellation, selected-week visibility and horizontal paging. Dart analysis of the changed files passed. The full run passed 11 tests, skipped the optional live service test and failed the new busy-day case because its fixture lacked a calendar name. The fixture was corrected. Approval review timed out on reruns, and the isolated Flutter runner could not bind a loopback socket. The corrected busy-day test, full suite, updated APK and device behavior remain unverified.

Follow-up on 04309c8: the standalone busy-day test passed with the corrected fixture. All 12 local cases have now passed across the runs. Flutter analysis passed. A standalone debug APK build succeeded, and apksigner verification and zipalign checks passed. The optional live API test and physical device checks were not run.

## 22 December 2026 · Calendar creation, weather and build metadata

Based on 7875b7f. Web type check, Node tests, launcher and Compose checks passed. A temporary production build contained the fresh UTC build time and short Git revision. A native launcher simulation with stubbed npm and PostgreSQL built on the first run, reused the same revision, then rebuilt after the revision changed. Dart analysis of lib and test passed.

Automatic approval review timed out twice for the Docker integration suite, Flutter host command and debug build. The sandbox blocks Flutter SDK writes and loopback test sockets. The existing APK was inspected before the changes (lol.soymilk.kalendae, code 5). The new debug code, signature comparison, physical upgrade, live Flutter calendar creation and browser assertions still need verification.

All 13 non-live Flutter cases passed across direct flutter_tester runs using a temporary SDK copy and a socket-free test_api runner. This includes the new drawer creation, blank name, color, failed save and retry case and the selected-day forecast check. The sign-in asset case initially timed out, then required APP_NAME when UNIT_TEST_ASSETS was supplied. It passed with both Flutter test environment variables set. The handoff manifest passed.

## 22 December 2026 · Android background sync and shared profile

Working tree based on 7875b7f, including the pending calendar changes. Web type check, three Node test files, launcher checks, JavaScript syntax checks, production Nuxt build in an isolated directory and handoff manifest passed. A disposable embedded PostgreSQL cluster in single-user mode ran the previous schema, inserted a fixture account, applied the new schema twice and preserved the original username, edited display name and avatar color with migration version 4. No live preview was modified.

Dart analysis passed. All 17 non-live Flutter tests passed across direct flutter_tester runs with a socket-free runner. Updated the settings test to account for the fourth field, scroll to the password button and identify the username tile separately from the input hint. Tests covered profile submission, wrong password confirmation, schedule on queue insertion, same-operation retry after HTTP 503, retained edits after 401/403/410, and a competing SQLite writer. Drift warned about two instances in that last test, which deliberately uses separate connections. SyncJob.java and MainActivity.kt compiled separately against Android 36 and the local Flutter embedding after adding the AndroidX lifecycle dependency to the standalone Kotlin classpath.

Automatic approval review timed out on the Docker and debug APK commands including user-approved retries. The Android package on disk predates these changes. Real Android scheduling, battery restrictions, reboot, upgrade and background Flutter plugin registration remain unverified. On a disposable account, create an offline event, press Home, restore network access and verify on the web that the event appears once before reopening Android.

The native loopback test fallback also timed out in approval review before starting. The new API, live Flutter and Playwright integration cases remain unrun.

## 22 December 2026 · Manual approval verification

On codex/calendar-updates based on 7875b7f, the standard Flutter analyzer and 17 host tests passed. The separately seeded live Flutter case passed against disposable Docker PostgreSQL, including offline replay, profile update and calendar creation. The alpha.5-dev debug APK built for lol.soymilk.kalendae with code 62240313. apksigner verified the same certificate as the prior local code 5 build, zipalign passed, and the packaged manifest contains SyncJob.

The first two Chromium runs timed out after reopening a tab offline. Diagnostics showed navigator.onLine true without an online event. Added a 2–60 second backoff for pending web writes after transient failures. Web type check, Node tests and a fresh Docker production build passed. Full HTTP, DAV, profile, password, restart persistence, live Flutter, LAN browser simulation and Chromium offline reopen/reconnect, profile, weather, settings and recurrence checks passed on rerun. The restart health check recovered after a connection reset. The disposable project was removed. Actual Android installation, process death, background scheduling and reboot on a phone remain untested.

The user confirmed that sync worked on reconnect. Process termination and reboot were not separately verified.

## Nitro route refactor

Starting at 47f518e on codex/framework-refactor, Nuxt type checking and all three web test files passed after resolving missing imports and validating UUID inputs. Production Docker, disposable PostgreSQL service and restart, DAV, live Flutter and both Chromium suites passed. The restart probe needed one retry. Added coverage for no-store, authentication, content type, malformed JSON and a mismatched origin with the Android header.

## API fallback and Vue component extraction

After 51e7d7c, the production integration suite also checked an authenticated unknown API path returns HTTP 404. The fallback handles no business endpoints. The service and restart, DAV, live Flutter and Chromium suites passed. The restart health check needed one retry.

Nuxt type checking and all three web test files passed with the extracted Vue components and composables. The same production run exercised the new sign-in, calendar creation, profile, weather, event editor and offline flows in Chromium. The service worker shell version changed to refresh the client bundle.

## Flutter planner and settings extraction

Flutter analysis and 19 host tests passed, including two new planner model cases for week layout, hidden calendars, search, Trash, ordering and exclusive end dates. The host command skipped the separate live API case by design. Phone installation and Android background scheduling were not exercised in this check.

## Flutter data layer

After extracting the HTTP transport and Drift cache, Flutter analysis, all 19 host tests and the separately seeded live Flutter case passed. The live test uses the same profile and calendar export methods as the UI. It checked the exported ICS, replayed an offline edit in a second store and created a calendar. No database migration was required.

The debug APK for `lol.soymilk.kalendae` built with version `0.1.0-alpha.5-dev` and code 62253732. apksigner verified the prior local certificate, zipalign passed, and the packaged manifest lists SyncJob. No physical device installation, reboot or OS background scheduling test was run.

## Vue form actions

Moved multi-step sign-in, subscription, sharing, history, session and inbox actions into named Vue handlers. Nuxt type checking and all three web test files passed. The combined production build passed the disposable PostgreSQL service, DAV, restart persistence, live Flutter and both Chromium suites. The restart probe recovered after one connection reset. Chromium reported its expected network error during simulated offline use and synced the event after reconnecting. Docker removed the disposable project and its volume.

## Web stylesheet organization

The production and Chromium runs above used the new stylesheet imports and service worker shell version 10. Concatenating the ten files in import order reproduced the previous stylesheet byte for byte. The local launcher and Compose binding checks and all eight handoff manifest entries passed.

## Keyword-based event illustrations

From 1fdb19d, added 25 original illustrations with 146 English and German title keywords. Nuxt type checking, four web test files, the Docker production build, PostgreSQL, DAV, restart persistence, LAN sign-in and Chromium passed. The restart probe recovered after a connection reset. Verified the train banner offline and the pending row image after reopening offline. Reviewed desktop and narrow browser screenshots.

Flutter analysis, 21 host tests and the separately seeded live Flutter sync case passed. The alpha.5-dev debug APK (62453586) contains all 25 WebP assets. zipalign and apksigner passed and the signing certificate matched the previous build. Handoff checksums passed. No physical phone installation or manual device check was performed.

## Expanded event artwork

Added 67 locally bundled illustrated badges using Lucide artwork with its license. The 92 images cover 617 keywords in both clients. Nuxt checks and eight web tests passed, including asset parity and 18 matches in 20 synthetic example titles. This sample does not estimate actual user coverage.

## match all illustrations to the original filled artwork

Redrew the 67 badges as flat illustrations. Compared the first 25 against fbd4a19 byte for byte, reviewed the gallery and passed all eight web tests.

## allow device-only calendars and optional server login

Skip login to work in a separate SQLite snapshot. Settings offers server login. Device events remain private and return on sign-out. Flutter analysis and 22 host tests passed including device storage isolation.

## keep the expanded calendar at six rows

The grid uses 42 cells for either week start. Dart analysis and Flutter host tests passed.

## swipe the entire agenda including its handle

Horizontal drags use the day pager across the lower sheet. Flutter analysis and host tests cover a populated row, return via handle, vertical scrolling and empty days.

## adopt Tailwind utilities for settings and reminder layouts

A1 adds Tailwind v4 via Vite without a reset. Settings and reminder layouts use template utilities, preserving shared styles and media rules. Type checking, eight tests and the production build passed.

## manage shared preferences with Pinia

A2 installs the Nuxt Pinia module and moves reactive preferences into a store. Device persistence, weather lifecycle and Dexie replay remain separate. Type checking, eight tests and the production build passed.

## publish the REST contract and verify route coverage

A3 publishes /openapi.json for 23 operations with authentication, schemas and errors. Nuxt checks and nine tests passed, including method and operation ID parity.

## generate typed API methods from OpenAPI

A4 adds npm run generate:api in web. Setup checks, access, history, dismissal, logout and queue replay use the generated transport. Nuxt checks and ten tests passed. The build-only openapi-typescript package reports maintenance mode.

## generate Dart API methods from the REST contract

A5 runs node scripts/generate-mobile.mjs at the root. The generated transport delegates to authenticated requests, keeps JSON objects as maps and validates export MIME types. Flutter analysis and host tests passed.

## split repeat series from a selected occurrence

B2. Web and Android can change future dates from a later occurrence. Uses an atomic revision-checked online split or a local device transaction. Imported exceptions are rejected for safety. Nuxt typecheck, web tests, Flutter analysis and host suite including count and end-date tests passed.

## move events between writable calendars

B3. Both editors can move a whole event and retain its UID. Online moves require a current revision and write access on both sides. The source remains in trash. Device moves stay local. Web unit tests, typecheck, Flutter analysis and host tests passed. Live replay assertions added for the integration run.

## add visual weekly and ordinal monthly rule builders

B4. Expand Custom rule to pick an interval, weekdays or a position such as last Friday. Replace rule explicitly before saving. Raw RRULE remains editable. Nuxt typecheck, unit tests, Flutter analysis and host tests passed.

## edit owned calendar names and colors

C1. Pencil actions in the drawer reuse the creation form for server and device calendars. Flutter analysis and host tests passed.

## manage external calendar subscriptions

C5. Connected users can add HTTPS ICS URLs, refresh and confirm removal in Settings. Flutter analysis and host tests passed.

## configure regional holiday calendars

C6. The subscriptions panel supports country, optional region and current interface language. Flutter analysis and host tests passed.

## list and revoke other signed-in devices

C7. Sessions show expiry dates and require confirmation before revocation. Current login is excluded. Flutter analysis and host tests passed.

## create and revoke CalDAV app passwords

C8. Named DAV credentials display once in a selectable dialog and can be revoked in Sessions. Flutter analysis and host tests passed.

## isolate split and move fixtures from browser seeds

The initial browser run found five cards instead of three. Moving API fixtures into a separate account resolved this. Disposable PostgreSQL, REST, DAV, restart, Flutter live sync, LAN and offline browser checks passed with original assertions.

## manage household accounts from Android

C9. Admins can list, add, disable and re-enable members. Disabling ends all their sessions. Admin accounts cannot be disabled. Updated both clients and contract. Typecheck, web tests, build, Flutter analysis and host tests passed.

## browse and search chronological agenda occurrences

C10. Agenda pages by year, expands recurrence and opens the selected day. Search still includes hidden calendars. Flutter analysis and host tests including year rollover passed. C9 integration also passed with non-admin denials and session revocation.

## map PostgreSQL tables and relations with Drizzle

L1. All 13 tables are mapped, including resource JSON and the membership relations. The household query uses the typed schema. Existing startup migrations remain authoritative. Nuxt typecheck and unit tests passed.

## type event rows and narrow request and error handling

L2. Replaced explicit any annotations in app and server sources with typed rows, field patches, unknown inputs and error narrowing. Raw PostgreSQL helpers still default to driver rows, and mobile wire data still uses JSON. Nuxt typecheck and unit tests passed.

## enforce ESLint and Prettier in CI

L3. Added npm run lint and npm run format for application, server and shared source, excluding generated clients. Added stable Vue keys. Lint, formatting checks, Nuxt typecheck and unit tests passed locally.

## preserve PostgreSQL deletion timestamps on raw reads

Live REST deletion caught a TypeError from treating a raw driver timestamp as a Date. Model raw deletion timestamps as strings. Rebuilt and verified live deletion, recovery, split, move and permission checks.

## move interface labels into Vue and Flutter catalogs

L4. Vue I18n and generated Flutter ARB localizations cover 162 web and 153 mobile message pairs. Some dynamic messages remain inline. A production build exposed two multiline template handlers after formatting, now extracted into named functions. Lint, typecheck, unit, build, Flutter analysis, host tests, live service and bilingual Chromium checks passed.

## organize calendar, account and event features

L5. Vue feature components use explicit imports and Flutter groups account, calendar and event screens beside planner and settings. Web lint, unit, typecheck, production build and Flutter analysis and host tests passed.

## extract account, sharing, calendar and sync services

L6. Method-specific handlers delegate database work to domain services. HTTP headers, cookies and request parsing stay at the transport boundary. Lint, typecheck, unit, build, disposable PostgreSQL, DAV, live Flutter and browser suites passed.

## opt into predictive back callbacks

O2. Enabled the Android manifest flag and verified that both themes use the predictive transition already provided by this Flutter SDK. Flutter analysis and host tests passed. Physical gesture verification is outstanding.

## add a dedicated household administration dashboard

P1. The admin-only /admin page shows account totals, creation and controls for disabling and re-enabling members. The shell cache version was increased. Lint, typecheck, unit, production build and live suites passed. Chromium exercised disable and re-enable on a fixture account.

## open server login safely from device-only settings

A device snapshot has no account. Added a widget test for Skip → Settings → Connect and a live test for keeping device events private through login and logout. Flutter analysis, 25 host tests, separate live sync and the browser suites passed.

## preserve detached and skipped dates across series splits

B2 follow-up. Future edits now partition EXDATE and detached events by original recurrence date while updating future UIDs. Unsupported exceptions at the boundary, re-anchoring an exceptional series and incompatible reference zones still fail safely. The handoff fixture expands to the same dates across DST. All 13 web tests, lint, typecheck and production build passed.

## verify visual rules and denied calendar moves

The Android widget test applies multiple weekdays and an ordinal month. Chromium creates a last-Friday rule in German. A live move to an inaccessible calendar leaves the original revision unchanged. Flutter analysis, 26 host tests and all isolated integration suites passed.

## record offline usage, admin controls and verification results

31 December 2026. Node 26.15.1 lint, formatting, Nuxt typecheck, 13 web tests, production build and both client regenerations passed. Flutter analysis and 26 host cases passed. The optional live case passed separately with disposable loopback PostgreSQL, REST, DAV, restart, LAN sign-in and bilingual Chromium. Launcher and Compose binding checks and all handoff checksums passed. The admin screenshot uses synthetic accounts. The debug APK 0.1.0-alpha.5-dev code 63047931 passed signature and alignment checks, matches the earlier local certificate, enables predictive back and includes 92 illustrations. No physical phone, live SWAG, Thunderbird or full Compose deployment was tested in this run. npm reported 12 moderate and 2 high dependency findings during install. No automatic dependency fixes were applied.

## animate vertical month swipes in the calendar

The six-row grid tracks vertical drags and snaps to adjacent months under fixed weekday labels. Horizontal month and week paging, day swipes and the divider remain independent. Paging restores the preferred day after a shorter month. The agenda slides and fades with reduced-motion support. Flutter analysis and 29 host tests passed, including partial drags, month-end reversal, year boundaries and reduced motion. The separate live API case was skipped for this UI change. Debug APK 63049018 passed signing and alignment checks with the prior certificate. Handoff checksums passed. Physical device behavior was not verified.

## pull authorized event changes by revision

D1. Both clients merge deltas over the committed snapshot. Calendar membership changes reset the cursor. Legacy GET state remains available. Web unit tests and typecheck passed. Flutter analysis and host tests passed.

## page bootstrap and delta pulls by revision

D2. Page at most 200 resources per response, default 100. Clients stage pages in memory and commit only after the final response. Added single-row pagination parity to service tests. Web tests, typecheck, Flutter analysis and host tests passed.

## retain rejected operations for review and recovery

D4. Failed local changes are stored atomically with reconciliation. Settings provides selectable data, retry and confirmed discard. Lost calendar access removes content and retains a notice. Web tests, typecheck, Flutter analysis and host tests passed.

## isolate rejected edits and preserve event ordering

D6. Both queues continue with independent events and hold later edits to the rejected event with status 424. A worker regression covers retry order. Web tests, typecheck, Flutter analysis and host tests passed.

## bound and randomize transient retries

D7. Transient failures get up to six foreground retries with jitter capped at 60 seconds. Successful sync resets the counter. Manual and reconnect triggers remain available. Android JobScheduler starts exponential retries at 30–60 seconds. Web tests, typecheck, Flutter analysis and host tests passed.

## show last successful sync and actionable queue status

D5. Settings show persisted last pull time, waiting and rejected counts, retry, connectivity guidance and dependency recovery on both clients. Web tests, typecheck, Flutter analysis and host tests passed.

## add a sync troubleshooting screen

O9. Open sync details from Settings or the navigation drawer footer for account, origin, retry, edit review and Android background guidance. Local calendars keep the device-only footer. Flutter analysis and host tests passed.

## synchronize personal defaults across clients

D10. Save six defaults under New events. They travel with account sync. Apply explicitly on another device to preserve device overrides. Theme, language, calendar visibility and weather location remain local. Migration 5 adds nullable account preferences. Web tests, typecheck, Flutter analysis and host tests passed.

## manage private WebCal links

C3. Settings lists owner feeds by creation time and identifier. Show a new read-only URL once for copying and confirm revocation. No raw feed URLs are persisted by the client. The longer settings list requires scrolling to Info in the widget test. Flutter analysis and host tests passed.

## import ICS files through the system picker

C4. Signed-in users can choose a writable calendar and UTF-8 file up to 1.5 MB. The authenticated server parses it without writing. Confirmation enqueues original series atomically and skips existing UIDs including Trash. Device-only import is unavailable. Added a queue regression and service cases. Web tests, typecheck, Flutter analysis and host tests passed.

## review and select ICS series before saving

G5. Both clients show event intervals, time zones, location, notes, recurrence, reminder offsets, exception counts and complete ICS by UID. Duplicates remain visible and disabled. Users can select series or cancel before queuing writes. Web tests, typecheck, Flutter analysis and host tests passed.

## identify and manage active devices

F2. Migration 6 adds creation and activity timestamps, updating activity at five-minute intervals. Web and Android mark the current session, support renaming and can revoke other browsers and phones together while keeping DAV credentials. Existing sessions show unknown creation times. Web tests, typecheck, Flutter analysis and host tests passed.

## show private security activity on both clients

M5. Migration 7 records sign-ins, failed password logins for known accounts, logout, credential, WebCal and account changes. Show up to 100 own entries within 90 days. Only time, event type and channel are returned. Added account isolation assertions. Web tests, typecheck, Flutter analysis and host tests passed.

## reuse native dialogs and form controls

L7. Nuxt components share modal dismissal, labelled fields, busy submit buttons and status or alert semantics. The calendar, inbox, event and session dialogs retain native focus management. Web tests and typecheck passed.

## share brand and avatar design tokens

L8. The Nuxt and Flutter brand, accent and avatar colors come from web/shared/design.json. Regenerate with node scripts/generate-design.mjs and verify with --check. Preserve platform-specific theme surfaces and layout. Web tests, typecheck, Flutter analysis and host tests passed.

## warn before saving overlapping appointments

N7. Both editors offer cancel or save anyway on timing conflicts across accessible calendars. Compare exclusive ends, exclude the edited event and Trash and expand recurring dates up to 366 days from the relevant date. Added web and Flutter overlap regressions. Web tests, typecheck, Flutter analysis and host tests passed.

## preserve recovery after access loss or oversized edits

D4/D6. Redacted dependent edits retain only a permission notice. Treat HTTP 413 as a reviewable rejection so separate events continue uploading. Exercise individual failure statuses in the worker test. Web tests, typecheck, Flutter analysis and host tests passed.

## Import and browser regressions

G5 follow-up. Immediate file selection could be ignored during the access lookup. Calendar member loading now runs independently. Chromium imported a selected series, reopened the file and verified that existing UIDs were disabled. Typecheck and lint passed.

The original browser script dismissed the new conflict warning and looked for an English close label in German. The updated script verifies cancellation, acceptance, both languages, selective import, duplicate detection, session rename and the activity log. The production browser tests passed. Formatting of the service fixture and design generator was normalized. The generated palette check passed.

## Final verification of the sixteen roadmap changes

- Passed 14 web tests, Nuxt typecheck, lint and production build. Build warnings include CSS sourcemap deprecation and the ES2019 BigInt target. The Node runtime tests passed.
- Passed Flutter analysis, 32 host tests and the separately seeded live Flutter test.
- Disposable PostgreSQL passed REST, DAV, access isolation and restart tests. Chromium passed LAN and offline suites.
- Local Compose and Podman/Quadlet configuration checks passed, the latter after retry with runtime directory access. Handoff checksums passed.
- Debug APK 0.1.0-alpha.5-dev code 63051932 passed signature and alignment checks with 92 illustrations and predictive back enabled. APK SHA-256 `d2c82820120ee2006cba9433d14ce9d10ff31268bc01d6e14b5a8b7aacf21dcb`. Installation, native picker and background execution on physical hardware remain unverified.

## define acceptance checks and split project instructions

Workflow Scoped instructions and review queue added. Historical completion labels require new evidence. Handoff checksums and 39 tracker rows verified.

## restore the desktop sidebar toggle

Sidebar A1 regression. Rename the conflicting collapse class. Chromium must shrink and restore the rail using the visible button. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## generate shared theme and layout tokens

L8 Generated CSS and Dart tokens with parity test, including themes, spacing, type, shape, motion and elevation. Platform canvas values remain distinct. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed.

## use shared controls across feature forms

L7 Shared buttons, labelled inputs, typed selects, checkboxes, notices and native dialogs cover forms across account, settings, event, admin and calendar views. Specialized file, date, multi-value and navigation controls retain native semantics. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## migrate application layouts to Tailwind utilities

A1 Migrated shell, calendar, account, forms, settings and narrow layouts. Removed eight redundant stylesheets. Global defaults, palette and calendar state rules remain. Added grid checks for desktop and tablet. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## translate navigation labels and runtime feedback

L4 Translate accessible navigation, rejected operations and account, permission, input and offline failures. Keep proper names, protocol identifiers, user content and file formats intact. Added German UI and catalog regressions. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

## move account calendar and sync state into Pinia

A2 Pinia setup stores own shared state. Account identity derives from the atomic calendar snapshot. Dexie and replay stay in the repository. Added a store isolation and permission regression. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## specify sync and import models and operation errors

A3 The 29-operation contract documents concrete success shapes, cursor fields, exceptions, nullable timestamps, preference constraints and error examples. Regenerated both clients and extended parity checks. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed.

## route every REST operation through the generated client

A4 Converted authentication, account, calendar, sharing and weather calls. Generated download URLs retain browser download behavior. Only the shared transport calls fetch. Added URL encoding regression. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## generate and use typed REST request and response models

A5 Generated Dart request constructors and nested response decoders from OpenAPI. Migrated mobile calls, including weather and session variants. JSON stays at transport, persistence and existing domain boundaries. Tests cover malformed responses and field patch round trips. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

## validate REST responses and persisted calendar edits

L2 Generate runtime Zod response checks, type Dexie snapshots and queued edits, narrow SQL rows, and isolate malformed Drift operations. Added negative tests for invalid pages and queued edits. Stored JSON still supports the local-only calendar format. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

## version PostgreSQL upgrades and use typed Drizzle queries

L1 Tested empty startup, versions 1 through 7 with retained account and event data, repeat startup, unsupported history and failed upgrade rollback. Converted account, household, calendar, history, activity and access queries. Specialized parameterized SQL remains. Added CI coverage. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## separate calendar views, draft rules and offline replay

L5 Extracted the web toolbar, agenda, shared settings views and preference persistence. Separated Flutter draft validation, conflict confirmation and ordered queue replay. Tested search focus, civil ends, reminders, rule validation and retry behavior. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

## separate HTTP adapters, calendar services and persistence

L6 Removed the mixed store module. Split credentials, request checks, permission checks, subscription downloads, session keys and journal writes. Routes delegate queries. Feature-specific parameterized queries stay with services. Added architecture tests and exercised REST, DAV and ICS. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

## preserve calendar contrast on narrow screens

Contrast A1 follow-up. Limit the light hover background to wide layouts. Capture the phone view after transitions finish and assert both selected and regular date contrast. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## share the settings and administration layout

Settings L5 and A1 follow-up. Both views use a common header, content area and panel. Removed duplicate layout rules from the outer settings container. Added a narrow-screen spacing check. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

## Priority 1 and 2 verification

1 January 2027. Tested the [reviewed scope](acceptance.md) through `ac7b46b` on the local branch. Changes after the mobile build affected web UI, tests and documentation only.

- Web type checking, lint, formatting, 21 tests and the production build passed. Vite still warns about large chunks and a deprecated CSS source map setting.
- Disposable native PostgreSQL 19 passed nine migration checks, REST, DAV, ICS, restart persistence and the seeded live Flutter test. The first run after splitting the server failed to load a type-only dependency in standalone Node. Corrected the import and reran all checks. PostgreSQL 17 CI was configured but not run here.
- Chromium passed desktop, tablet, phone-width, LAN sign-in, offline reopen and replay, preferences, routing, recurrence and reminder checks. The simulated offline interval produces an expected network disconnect. The launcher and Compose binding checks passed. This run used the native server for integration.
- Flutter analysis and 38 host tests passed. The one live case skipped in the host run passed separately with the disposable server. Generated API clients and design files match their sources. The handoff manifest passed.
- Debug APK `0.1.0-alpha.5-dev` was built locally. The code increased from 63051932 to 63135049. Signature verification matched the existing debug certificate and ZIP alignment passed. APK SHA-256 `679054fb276f92513af1ed183e332bcf64fdb7b1b5babff8bdbf72c94ddb8e18`.
- No physical phone installation, in-place upgrade, predictive back or external deployment was tested in this pass.
