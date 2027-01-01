# kalendae

Read [the handoff](docs/handoff/START-HERE.md), [implementation specification](docs/handoff/Kalendae-Spec-v2.md) and [current test record](docs/status.md) before editing. The repository already contains both clients and the server. The specification includes future goals.

## Establish where the work will land

Run `pwd -P`, `git rev-parse --show-toplevel`, `git status -sb`, `git log -1 --oneline` and `git remote`. Compare the root with the user's selected local directory. Report the actual checkout and branch. A writeable sandbox copy can have a separate history and no remote. If the task requires the user's local clone and it is absent, say so before making changes elsewhere. Preserve local changes and the existing remote. Redact credentials and private URLs. Do not push, publish or deploy without authorization.

## Preserve the product

- Keep one application origin for the web client, Android, REST, DAV and ICS. Keep HTTPS as the normal configuration. Preserve the explicit private IPv4 test exception.
- Preserve event UIDs, detached exceptions, date-only semantics, operation receipts, access checks, DAV preconditions and queued edits. Distinguish last accepted REST field changes from conditional DAV writes.
- Keep the lowercase wordmark, 1B artwork, light desktop rail, compact spacing, indigo mobile split, orange add control, stable English URLs and English/German interfaces. Check both clients for shared changes.
- Use disposable databases, accounts and profiles. Never commit secrets, keys, personal calendars, private exports, local configuration or generated builds.
- Commit one tested change at a time using Conventional Commits, for example `refactor(api): split the REST routes by method`. Follow [operations](docs/operations.md), update evidence in [status](docs/status.md) and record what actually ran, skipped or failed. Check the handoff manifest after changing its inputs.

## Scope and architecture

Use [web instructions](web/AGENTS.md) for Nuxt and Nitro and [mobile instructions](mobile/AGENTS.md) for Flutter and Android. Cross-client work follows both. Read [architecture](docs/architecture.md) for the current boundaries. PostgreSQL owns shared calendar history. Local snapshots and outboxes belong to each client. Device-only data stays separate even after sign-in. Preserve shared calendar semantics and backward-compatible transports across upgrades.

Consult relevant skills in `.agents/skills/` when available. Check version-sensitive suggestions against the lockfiles and installed SDKs. Local skills supplement this repository's instructions and do not authorize deployment or destructive actions.

## Definition of done

Track the [39-item review](docs/acceptance.md) before adding future features. Agree on observable acceptance criteria and identify the existing implementation first. Mark an item complete only when all applicable checks pass.

- Implement the full agreed behavior and migrate existing callers wherever migration was requested.
- Remove superseded code where appropriate. Follow the relevant framework conventions.
- Add automated coverage for the requested behavior, including failure paths. Exercise both clients for shared changes.
- Document actual behavior, limitations and verification. Identify blocked checks explicitly and keep the affected item open.
- Make a separate tested Conventional Commit per item. Record the item ID, scope and evidence. A dependency, example or successful build alone cannot establish feature completion.

## Agent knowledge maintenance

When changes affect architecture, dependencies, development commands, security requirements, deployment procedures or established conventions:

- Review the relevant AGENTS.md files.
- Review affected project-specific skills.
- Update outdated instructions alongside the implementation.
- Keep documentation consistent with the actual codebase.
- Avoid duplicating information across multiple files.
- Prefer references to authoritative project documentation.
- Clearly distinguish implemented behavior from planned features.
