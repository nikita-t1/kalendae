# Verification plan and environment record

## Starting point on 21 December 2026

No Kalendae code was built during preparation. The following results were obtained from disposable probes in the originating workspace. The probes and temporary installations were removed. Recheck the target machine before development. These observations are neither project version pins nor application test passes.

| Probe | Evidence | Still to prove |
|---|---|---|
| Host | Linux x86_64, about 19 GB free. Git 2.56.1 initialized a disposable subdirectory. Workspace root was not a usable Git worktree. | Use a writable project directory and verify remotes before any push. |
| Web | Node 24.24.0, pnpm 11.25.0 and npm 11.21.3 present. A temporary Nuxt 4.7.1 production build succeeded. | Pin compatible versions, lock dependencies, build SSR and offline assets in CI. |
| HTTP | A Nuxt catch-all route received PROPFIND, REPORT, MKCALENDAR, PUT, DELETE and OPTIONS on one local port. | Test XML, authentication, preconditions, sync tokens, path handling, TLS, SWAG and real Thunderbird. The probe only echoed verbs. |
| Browser | Playwright opened a local page at 390 and 1440 px using a temporary Chromium binary. The default executable was absent. | Reinstall a compatible browser. Test real interactions and offline reload in an isolated profile. |
| Database | A disposable PostgreSQL 19.0 instance ran over loopback TCP. Drizzle created a temporary table, inserted 42 and read it back inside a transaction. Unix sockets were unavailable. | Run migrations, concurrent writers, restart and restore against the chosen production major. |
| Mobile | Java 21 runtime present. Flutter, Dart, JDK compiler, Android SDK, adb and emulator absent. No KVM device. Metadata URLs responded. | Install compatible toolchains or use a properly equipped runner. Confirm a real APK builds, installs and runs. Test reminders on Android hardware. |
| Deployment | No Docker daemon, Compose, SWAG or Thunderbird available in the original environment. | Run deployment tests on a disposable AMD64 Docker host and Thunderbird on a machine with GUI access. |

## Development sequence

1. Inspect repository instructions and uncommitted changes. Inventory Node, pnpm, Git, Docker Compose, Flutter, Java compiler, Android tools, browser and available disk. Record versions and missing tools. Pin project requirements separately.
2. Keep zero-config development fixtures separate from production data. Use a disposable database for every suite. Never run schema resets against an operator instance. Confirm the target DB identity before destructive test setup.
3. Establish CI jobs for server types and unit tests, PostgreSQL integration, web UI, Android build and Compose health checks. Require package scripts for lint, typecheck, unit, integration, end-to-end, production build and client regeneration checks. Include frozen lockfiles and run from a clean checkout.
4. Implement tests early for civil dates, permissions, stale edits, receipt replay and proxy routing. Use the same input and expected data in TypeScript and Dart. Compare actual screenshots to the approved layout at phone and desktop sizes. Never embed the illustration as the UI.
5. Keep a dated release report containing the revision, environment, commands, results, redacted logs, artifacts and manual evidence. Track skipped tests with a concrete reason and retry instructions. Require an actual pass for each release-critical workflow.

## Acceptance matrix

All cases below start unrun. Assign each a result and evidence path in the implementation repository.

| ID | Exercise | Pass condition |
|---|---|---|
| DEP-01 | Start Compose on a fresh volume and restart both services. | One HTTPS origin, one application listener, private persistent PostgreSQL. Readiness waits for migrations. |
| AUTH-01 | Race two first-account requests, then try public signup. | One admin. Public registration closed. Admin can provision a partner. |
| ACL-01 | Try private and shared data from owner, editor, viewer, unrelated admin and revoked device. | Identical policy on REST, DAV, history, notifications, search, trash and feeds. No private titles leak. |
| UI-01 | Render agenda.json at 390 × 844 and 1440 × 900 in English and German. | Correct layout, order, local times, keyboard focus, touch targets and pending indicator. No placeholder art. |
| UI-02 | Swipe Dec 21 to empty Dec 22, then cross Dec 31 and Jan 1. Collapse month and scroll a crowded day. | Highlight tracks selection, empty day stays visible, vertical scroll never changes date. |
| UI-03 | Test dark, system and AMOLED, custom calendar colors, Sunday start, ISO weeks and large text. | No clipped controls or invisible focus. Preferences survive restart. |
| TIME-01 | Import recurrence.ics, expand the expected window, export, reimport and query over DAV. | Compare expected.json semantically. No duplicate series, lost exception or shifted all-day date. |
| TIME-02 | Edit one occurrence, future occurrences, then entire series. Move an exception across a query window. | Original recurrence identity preserved. Correct visible counts and reminders. |
| SYNC-01 | After setup disconnect Android and installed PWA. Create, edit, search and delete. Force close both. | Offline reopen works. Pending items survive. Reconnect yields identical calendar across clients. |
| SYNC-02 | Drop server response after commit, replay twice, then pull during newer local edits. | One mutation, one notification per recipient, no erased local intent or skipped revisions. |
| SYNC-03 | Change the same title on two devices with clocks 48 hours apart. Reconnect in reverse order. | Last accepted write wins without prompts. Earlier version recoverable. |
| SYNC-04 | Delete a series while phone is offline. Replay a stale edit and explicitly restore from Trash. | No accidental recreation. Restore publishes a fresh revision and reschedules alarms. |
| DAV-01 | Use a fresh Thunderbird profile with only the base domain and app password through SWAG. | Discover allowed collections. Create, modify, delete and restore a recurring event across clients. |
| DAV-02 | Reuse an old ETag, request an invalid sync token and revoke a credential. | Conditional write fails safely, full resync recovers, revoked credentials no longer work. |
| FEED-01 | Subscribe from another client, refresh after editing, revoke one of two links. | Correct ICS content, independent revocation, no credentials in logs or busy-only data. |
| FEED-02 | Refresh a broken external feed and select a holiday subdivision. | Last good copy survives. Holiday dates work offline. Invalid destinations fail safely. |
| ALERT-01 | Set multiple reminders, snooze, reboot offline, change zone, revoke permissions. | No duplicate alarms, clear fallback, editing and deletion adjust scheduled reminders. |
| ALERT-02 | Partner changes shared event. Test browser permission allowed and denied. | Only authorized recipients see change, duplicates suppressed, in-app fallback available. |
| OPS-01 | Upgrade an earlier schema and restore backup into a clean database. | Data and revocations preserved. A stale client safely resynchronizes after the restore. |
| RELEASE-01 | Build from clean source, inspect dependencies, install test APK and PWA. | Reproducible instructions, license and source links, no production secrets, documented platform limits. |

## Fixture notes

The Monday fixture shows independent example states. The phone has a queued local edit for Climbing while the desktop shows the already-synced title. A pending state is local metadata and must never appear in iCalendar output.

The ICS fixture uses a UTC weekly event spanning the Berlin spring transition. Its local time shifts. The expected JSON also supplies a separate Berlin wall-clock series whose UTC time shifts instead. Test both. Use the exclusive end when displaying the all-day event. Compare by UID and original occurrence, not by serialized property order.
