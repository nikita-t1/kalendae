# Kalendae Android

Apply the [root workflow](../AGENTS.md). Consult local Flutter architecture, layout and integration testing skills and Dart testing, debugging and documentation skills when relevant. Match Flutter and Dart versions in pubspec.yaml and CI. Preserve the existing navigation unless a routing change is requested.

## Boundaries

- Keep widget rendering and platform interaction separate from domain rules, storage and transport. Inject dependencies at boundaries. Keep civil dates, recurrence exceptions and alarm offsets intact. Use generated ARB localizations in both languages.
- Preserve Drift transactions, the device-only snapshot, server snapshot and ordered outbox. Never upload local-only events implicitly. Foreground and headless workers must agree on receipts, data version checks and retry decisions. Store credentials in secure storage and keep them out of jobs and logs.
- Keep the six-row month, gestures, reduced motion, predictive back, system insets and keyboard access. Respect the system document picker and avoid broad storage permissions. Preserve debug signing continuity and increasing version codes.

## Verification

From mobile, use flutter pub get when dependencies change, flutter gen-l10n after ARB edits, dart format lib test, flutter analyze --no-pub and flutter test --no-pub. Add focused unit and widget regressions. Run the separate seeded live test in [operations](../docs/operations.md) for shared changes. Follow the [Android guide](README.md) for flutter build apk --debug --no-pub, signature and hardware checks. Separate simulator, host, live and physical-device evidence.
