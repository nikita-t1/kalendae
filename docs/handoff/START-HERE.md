# Kalendae • Handoff 2.0

**21 December 2026 · Pre-development · No application code included**

This package supersedes all previous Kalendae handoffs. It is complete without the original chat. The approved visual direction is the combined indigo-and-orange web and mobile reference below. Use the same calendar concepts across two independently implemented clients.

![Approved desktop and Android design](Approved-UI.png)

## Prompt to give the coding agent

> Build Kalendae following Kalendae-Spec-v2.md. Inspect Approved-UI.png, the design tokens, the fixtures, and Verification.md before editing. Recheck the target machine. Start with a working single-origin service, PostgreSQL and a real calendar round trip. Continue through every milestone, including Flutter Android, offline work, Thunderbird interoperability and deployment. Treat the approved behavior and acceptance tests as the contract. Preserve existing work. Make routine implementation choices independently and record them. Run actual tests, keep a progress log and distinguish passed, failed and unrun checks. Use disposable profiles and data. Deliver reproducible builds, source, operator documentation and evidence. Do not publish, deploy to the live homelab or use real credentials without separate authorization.

## Package guide

| File | How to use it |
|---|---|
| [Specification](Kalendae-Spec-v2.md) | Product decisions, interaction details, architecture, data integrity, protocols and release gates |
| [Approved UI](Approved-UI.png) | Single authoritative visual reference with desktop on the left and phone on the right |
| [Design tokens](design-tokens.json) | Brand values and proposed accessible surface roles for both frontends |
| [Verification](Verification.md) | Environment results, build checks and release test cases |
| [Agenda fixture](fixtures/agenda.json) | Deterministic UI state, timezone and sample events |
| [Calendar fixture](fixtures/recurrence.ics) | Import and round-trip data for recurrence and date-only events |
| [Expected outcomes](fixtures/expected.json) | Assertions for the fixture in UTC and Berlin time |
| [Checksums](SHA256SUMS) | Verify extracted files with sha256sum -c SHA256SUMS from this directory |

Only the two brand colors, reference layout and product decisions are fixed. Supporting surface shades, suggested API names, Germany as the first holiday region, 30-day recovery, and AGPL-3.0-or-later are implementation defaults. Record justified adjustments. If the illustration conflicts with real dates, localized content, accessibility or event data, use the data and the specification. Ignore any earlier palette or screenshot.

## First engineering checkpoint

Demonstrate the smallest complete trip through the system. Create a private event via authenticated REST. Discover and read it over CalDAV, edit it conditionally, then verify the changed title and revision via REST. An authorized feed shows the same event, an unrelated account cannot read it, and restart preserves the result. Run through one Node port and repeat through a disposable SWAG setup. This checkpoint reduces integration risk before polishing both user interfaces. It does not complete the release.
