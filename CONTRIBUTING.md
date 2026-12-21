# Contributing to kalendae

Start with the [architecture](docs/architecture.md), [known gaps](docs/status.md) and [product brief](docs/handoff/Kalendae-Spec-v2.md).

Work from main on a short-lived feature or fix branch. Commit small changes together with their tests. Preserve event UIDs and recurrence exceptions across edits. Check permissions on every read and write. Keep offline edits recoverable. Both app clients, WebCal and DAV must continue to work on one origin.

Follow the [test instructions](docs/operations.md) using disposable accounts. For a protocol change, include a regression test that uses real HTTP. For a UI change, check an empty day, a busy day, and an unsent change at desktop and phone sizes. Document what you ran and what remains unverified.

Use synthetic data in samples. Exclude credentials, backups, build outputs, device identifiers, private hostnames and calendar exports. Identify new dependencies and licenses. Keep contributions compatible with AGPL-3.0-or-later.

## Continuing alpha.5

Start with [the local checkout and context guide](docs/handoff/START-HERE.md). Identify the repository root, current branch, working tree and remote names before editing. The full bundle can fast-forward an existing alpha.4 checkout or the earlier six-commit update. Keep local work and the existing remote intact.

- For UI changes compare [current captures](docs/handoff/START-HERE.md#visual-references-and-language) at desktop and phone widths. Preserve the 1B mark, compact spacing, English route keys, translated labels, Back behavior and keyboard shortcuts. Check Sunday-first and year boundaries with weather and weeks enabled.
- For network changes cover both sign-in and later requests, the private-address opt-in, rejection cases and redirects. Use mock providers for repeatable forecast tests. Check export byte content and access in addition to the download name.
- For date changes use the [recurrence fixture](docs/handoff/fixtures/recurrence.ics) and [expected values](docs/handoff/fixtures/expected.json). Check both Dart and TypeScript. Keep the fixtures synthetic and preserve iCalendar line endings.
- For releases review the service worker cache key, both Info versions, Android build number, README, changelog, status and CI. Never infer a native or deployment pass from a widget render or configuration parser.

After changing a handoff input deliberately, review the diff before regenerating its manifest. From the repository root run the following.

~~~sh
(
  cd docs/handoff
  sha256sum Approved-UI.png Kalendae-Spec-v2.md START-HERE.md Verification.md design-tokens.json fixtures/agenda.json fixtures/expected.json fixtures/recurrence.ics > SHA256SUMS
  sha256sum -c SHA256SUMS
)
git diff --check
~~~
