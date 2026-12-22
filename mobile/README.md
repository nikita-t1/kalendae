# kalendae for Android · alpha.5-dev

The Flutter app uses the same server as the web calendar. Create an account on the web first. The application ID is `lol.soymilk.kalendae`. The current package version is `0.1.0-alpha.5-dev+5`. Production signing is unconfigured.

## Build and test

Start in `mobile/`. The [CI definition](../.github/workflows/checks.yml) selects Flutter 3.50.3 and Java 21. Android compilation also needs the SDK platform and build tools compatible with Flutter's compile SDK. The Kotlin/Java target in the app is 17. Linux host tests need a discoverable `libsqlite3.so`. Check the local machine even if a different runner succeeded.

~~~sh
flutter doctor -v
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
~~~

Debug APKs use seconds since 1 January 2025 UTC as the Android version code. Keep the same local Android debug keystore across builds. A different signing certificate (for example from a fresh CI runner) prevents an in-place update. Sync before troubleshooting and avoid uninstalling with pending edits.

A successful debug build produces `build/app/outputs/flutter-apk/app-debug.apk`. The [local build and signature checks](../docs/status.md#android-debug-build) passed for alpha.5-dev. Installation and device testing remain open. The live test is skipped unless `TEST_CALENDAR_URL` is set. Use the [isolated test sequence](../docs/operations.md) before the browser changes the seed. [The widget render](../docs/screenshots/flutter.png) comes from a test.

## Connect a test device

1. Confirm the installed server and APK include the required changes. Use a disposable account. The first login needs network access. The ordinary origin uses a trusted HTTPS certificate.
2. For an isolated LAN test, type the full origin, for example `http://192.168.1.50:3000`, and select **Allow local HTTP for testing**. Use a literal RFC 1918 IPv4 address or loopback. Paths other than a trailing slash, queries, fragments and embedded credentials are rejected. The client disables redirects. See [server configuration](../README.md#local-android-testing).
3. A physical phone's `127.0.0.1` reaches the phone itself. The emulator's `10.0.2.2` can reach the host loopback in a standard emulator setup. For a physical phone, run `bash start-local.sh --lan` from the repository root and use the printed address. Keep the same Docker or native mode as the account setup.
4. The saved URL and token allow subsequent sync to the same address. HTTP exposes the password, bearer token and calendar to interception. Finish pending edits and sign out before switching servers. An existing snapshot restricts reauthentication to the same server and account.

## Using the app

Open the drawer for sync, search, Trash, calendar visibility, Settings and sign-out. While online, tap **+** beside **My calendars** to create a calendar with a name and color. Swipe the upper calendar and lower agenda independently. Tap the divider for a week. Long-press a date to create an event. The editor uses the device zone for a new timed event, with a floating-time fallback for an unknown zone. Changes to an existing series affect the whole series.

| Settings page | Behavior |
|---|---|
| Appearance & language | System, light, dark or AMOLED and system, English or German |
| Calendar view | ISO weeks, Sunday start, 12-hour clock and event dots |
| New events | Writable calendar, start hour, duration and multiple reminder defaults |
| Weather | Search and choose a city, see the selected day’s high and low above its events, or turn the feature off |
| Export calendars | Download one readable server calendar and choose a destination via Android's document picker |
| Profile | View login and role, edit the shared display name and avatar color, and change your password online |
| Info | Version, server, account, quick guide and licenses |

Sync before exporting. A file contains the last server state and remains readable after revocation. Import and household administration are on the web. Weather sends a location search and rounded coordinates through the server to Open-Meteo. The [main guide](../README.md#calendar-display-and-export) covers provider terms and privacy.

## Reliability and device checks

One account is active at a time. Drift stores the local snapshot and queued writes in SQLite. The origin, token and settings use secure storage. Android backups are disabled. Keep a device lock and do not clear data or uninstall with unsent work. Sync runs on startup, changes, resume, manual request and a two-minute app timer. Each queued edit also schedules a persistent Android job. When the network is available the job can upload edits even after the app process exits. Android controls timing, including delays for battery restrictions. A LAN server still needs to be reachable. Force-stopping the app can interrupt scheduled work. Open it again after a force-stop.

To test, go offline, create an event, press Home, then reconnect without opening kalendae. Check from the web that the event appears once. Reopen Android to verify the pending marker clears. Repeat with the server temporarily unreachable.

The notification implementation plans up to 200 upcoming inexact alarms over a 366-day window and offers ten-minute snooze. Check permission denial, process death, Doze, reboot, daylight changes and deletion. Check native timezone lookup and saving a file, including cancellation and an unwritable destination. Test HTTP opt-in and HTTPS on the actual device. Record the device, Android version, build revision and observed behavior in [status](../docs/status.md).
