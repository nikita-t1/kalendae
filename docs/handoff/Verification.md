# Acceptance plan and evidence · alpha.5-dev

Reviewed 21 December 2026 against source through `883af82`. The [test record](../status.md) documents the environment and results. The [runbook](../operations.md) gives the order for reproducing checks. The original IDs below are retained so missing work stays visible.

## Coverage by release criterion

| Cases | What passed | Outstanding |
|---|---|---|
| DEP-01, OPS-01 | PostgreSQL on loopback with Nuxt restart and persisted edit. Older Compose parsing and Quadlet generation. | Fresh containers, PostgreSQL 17, SWAG, systemd, upgrade, restore and stale clients |
| AUTH-01, ACL-01 | Sequential duplicate bootstrap rejection, admin creation of second user, private data, viewer denial, editor writes and removal | Concurrent bootstrap and full role matrix across protocols and offline clients |
| UI-01–03 | Chromium at 1440, 390 and 360 px, German and English, route stability, selected and empty dates, week changes, Flutter gestures and preferences | Full fixture in each locale and theme, keyboard, large text, year transitions and physical touch |
| TIME-01, TIME-02 | TypeScript ICS fixture round-trip, Berlin DST, moved and excluded dates, Flutter wall-clock case | Full DAV reimport, scoped edits and cross-client exception parity |
| SYNC-01–04 | Chromium offline close/reopen and sync, Flutter queue replay, overlapping writes, lost replies, history restore and stale update rejection | Installed apps, process death, clock skew, multi-device revocation, old clients after restore |
| DAV-01–02 | Direct HTTP discovery, conditional writes, multiget, incremental changes, password revocation | Thunderbird, TLS proxy, invalid-token recovery on a real client |
| FEED-01–02 | Publication and revocation, Berlin holiday refresh, write denial and removal | External network failure cases, parallel grants, richer feed scopes |
| ALERT-01–02 | Event offsets, editor permission mock and server inbox behavior | Real notifications, denied permissions, snooze, reboot, timezone change, partner delivery |
| RELEASE-01 | Local web build, Flutter analysis, widget and HTTP tests | APK blocked by missing platform, real installs, source links, dependency review and hosted CI |

## Alpha.5 checks

| ID | Automated evidence | Additional manual check |
|---|---|---|
| WEEK-01 | Web December rows 49–53, collapsed week 52. Dart Sunday and Monday boundaries and preference reload. | Sunday-first across New Year on both clients with large text |
| LAN-01 | Client and server address tests. Flutter login over loopback HTTP using explicit opt-in. | Real LAN address and port, opt-in off, redirect rejection, HTTPS regression and app restart |
| MENU-01 | Web panel selection, Info license, language change, offline reload and event defaults. Flutter opens nested calendar and Info pages. | Narrow settings, Back behavior, all themes, admin-only visibility and screen reader labels |
| ICS-01 | Chromium download and filename. Flutter API response MIME type, calendar envelope and event content. | Kotlin picker, cancel, storage error, Unicode name, export after sync and reimport |
| WX-01 | Stubbed provider parameters, rounding, date mapping, cache reuse, selection/disable, high/low on narrow layouts | Live provider, no results, timeout, offline retry, location near midnight, attribution and long labels |

Use synthetic accounts and a fresh database. Treat the captured UI as evidence of layout under those conditions. Live Android, network and interoperability results require their own records. For each rerun, save the commit, tool versions, actual commands, test data scope, result and a sanitized failure description.

## Acceptance matrix

These are the complete pass conditions. Partial results above cover specific steps only.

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
