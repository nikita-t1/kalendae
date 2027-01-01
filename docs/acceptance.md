# Roadmap acceptance review

The [definition of done](../AGENTS.md) applies to each row. This is the review queue, separate from [historical evidence](status.md). Recheck means an implementation exists and still needs acceptance against this list. Open means a known gap remains. Record evidence with each change before closing a row. Finish this review before new features.

| ID | Review status | Acceptance criteria |
|---|---|---|
| A1 | Implemented | Tailwind throughout application layouts, visible sidebar controls and no obsolete stylesheet overrides |
| A2 | Implemented | Pinia owns shared account, calendar, sync and preference state |
| A3 | Implemented | REST operations, request and response schemas, error examples and parity checks |
| A4 | Implemented | Generated TypeScript methods replace handwritten endpoint calls |
| A5 | Implemented | Generated typed Dart requests and responses with validated decoding |
| B2 | Open | Future splits preserve exceptions and handle boundary cases |
| B3 | Recheck | Calendar moves preserve UID, permissions and offline behavior |
| B4 | Open | Visual recurrence configuration and round trips |
| C1 | Recheck | Owner and local calendar edits |
| C3 | Recheck | Owner WebCal creation, copy and revocation |
| C4 | Open | Device-only and connected ICS import with native picker |
| C5 | Recheck | Subscribe, refresh and remove external calendars |
| C6 | Recheck | Regional holiday subscriptions |
| C7 | Recheck | Inspect and revoke sessions |
| C8 | Recheck | Issue and revoke DAV credentials |
| C9 | Recheck | Household admin and denial cases |
| C10 | Recheck | Agenda paging, recurrence, visibility and search |
| D1 | Recheck | Deltas and changed authorization scope |
| D2 | Open | Resumable, bounded database staging across pages |
| D4 | Open | Editable recovery without disclosing revoked data |
| D5 | Open | Localized, actionable status and accurate success times |
| D6 | Recheck | Failure isolation and dependent ordering |
| D7 | Recheck | Jitter, retry limits and reconnect |
| D10 | Open | Automatic cross-device sync with deliberate overrides |
| F2 | Recheck | Device identity, timestamps and session control |
| G5 | Recheck | Import previews, exclusions and duplicate detection |
| L1 | Implemented | Typed Drizzle queries and versioned, upgrade-tested migrations |
| L2 | Implemented | Typed and validated API and persistence boundaries |
| L3 | Recheck | CI lint and formatting |
| L4 | Implemented | Localize runtime messages and accessible labels in both clients |
| L5 | Implemented | Separate feature, presentation and orchestration responsibilities |
| L6 | Implemented | Separate Nitro transport, services and persistence |
| L7 | Implemented | Reusable controls used across existing forms |
| L8 | Implemented | Shared theme, typography, spacing, shape, elevation and motion |
| M5 | Recheck | Security log scope and retention |
| N7 | Recheck | Conflict warnings and recurrence boundaries |
| O2 | Hardware pending | Predictive back on Android |
| O9 | Recheck | Troubleshooting entry points and actions |
| P1 | Recheck | Admin dashboard and access controls |

## Priorities 1 and 2

Priority 1 covers A1, L4, L7 and L8, including the sidebar regression and removal of obsolete layout CSS. Priority 2 covers A2–A5, L1, L2, L5 and L6. Implemented means the recorded software checks passed for that scope. See [the verification record](status.md#priority-1-and-2-verification) for the environment and limits of this pass. Keep the remaining items in the review queue before taking on new features.

## Implementation evidence

- **Workflow** `47da192` · Scoped instructions and review queue added. Historical completion labels require new evidence. Handoff checksums and 39 tracker rows verified.

- **Sidebar** `dadc521` · A1 regression. Rename the conflicting collapse class. Chromium must shrink and restore the rail using the visible button. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **L8** `a1d83c9` · Generated CSS and Dart tokens with parity test, including themes, spacing, type, shape, motion and elevation. Platform canvas values remain distinct. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed.

- **L7** `45b1c11` · Shared buttons, labelled inputs, typed selects, checkboxes, notices and native dialogs cover forms across account, settings, event, admin and calendar views. Specialized file, date, multi-value and navigation controls retain native semantics. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **A1** `979294d` · Migrated shell, calendar, account, forms, settings and narrow layouts. Removed eight redundant stylesheets. Global defaults, palette and calendar state rules remain. Added grid checks for desktop and tablet. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **L4** `c5d651d` · Translate accessible navigation, rejected operations and account, permission, input and offline failures. Keep proper names, protocol identifiers, user content and file formats intact. Added German UI and catalog regressions. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

- **A2** `f63406c` · Pinia setup stores own shared state. Account identity derives from the atomic calendar snapshot. Dexie and replay stay in the repository. Added a store isolation and permission regression. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **A3** `fc851aa` · The 29-operation contract documents concrete success shapes, cursor fields, exceptions, nullable timestamps, preference constraints and error examples. Regenerated both clients and extended parity checks. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed.

- **A4** `2053863` · Converted authentication, account, calendar, sharing and weather calls. Generated download URLs retain browser download behavior. Only the shared transport calls fetch. Added URL encoding regression. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **A5** `5d0e1dd` · Generated Dart request constructors and nested response decoders from OpenAPI. Migrated mobile calls, including weather and session variants. JSON stays at transport, persistence and existing domain boundaries. Tests cover malformed responses and field patch round trips. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

- **L2** `f963f59` · Generate runtime Zod response checks, type Dexie snapshots and queued edits, narrow SQL rows, and isolate malformed Drift operations. Added negative tests for invalid pages and queued edits. Stored JSON still supports the local-only calendar format. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

- **L1** `22634b8` · Tested empty startup, versions 1 through 7 with retained account and event data, repeat startup, unsupported history and failed upgrade rollback. Converted account, household, calendar, history, activity and access queries. Specialized parameterized SQL remains. Added CI coverage. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **L5** `eeed2df` · Extracted the web toolbar, agenda, shared settings views and preference persistence. Separated Flutter draft validation, conflict confirmation and ordered queue replay. Tested search focus, civil ends, reminders, rule validation and retry behavior. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

- **L6** `ba9b133` · Removed the mixed store module. Split credentials, request checks, permission checks, subscription downloads, session keys and journal writes. Routes delegate queries. Feature-specific parameterized queries stay with services. Added architecture tests and exercised REST, DAV and ICS. Web typecheck, lint, tests, production build, Flutter analysis and host tests passed. Disposable service, restart, live Flutter and browser suites passed.

- **Contrast** `837bbdf` · A1 follow-up. Limit the light hover background to wide layouts. Capture the phone view after transitions finish and assert both selected and regular date contrast. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.

- **Settings** `ac7b46b` · L5 and A1 follow-up. Both views use a common header, content area and panel. Removed duplicate layout rules from the outer settings container. Added a narrow-screen spacing check. Web typecheck, lint, tests and build passed. Disposable service, restart, live Flutter and browser suites passed.
