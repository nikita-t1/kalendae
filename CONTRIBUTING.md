# Contributing to Kalendae

Start with the [architecture](docs/architecture.md), [known gaps](docs/status.md) and [product brief](docs/handoff/Kalendae-Spec-v2.md).

Work from main on a short-lived feature or fix branch. Commit small changes together with their tests. Preserve event UIDs and recurrence exceptions across edits. Check permissions on every read and write. Keep offline edits recoverable. Both app clients, WebCal and DAV must continue to work on one origin.

Follow the [test instructions](docs/operations.md) using disposable accounts. For a protocol change, include a regression test that uses real HTTP. For a UI change, check an empty day, a busy day, and an unsent change at desktop and phone sizes. Document what you ran and what remains unverified.

Use synthetic data in samples. Exclude credentials, backups, build outputs, device identifiers, private hostnames and calendar exports. Identify new dependencies and licenses. Keep contributions compatible with AGPL-3.0-or-later.
