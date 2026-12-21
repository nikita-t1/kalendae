# Development tests and operations

## Reproduce the checks

Use a fresh throwaway database. The test scripts create users, write and delete events, generate credentials and revoke shares. Run only on a loopback test origin with no personal data. The scripts intentionally use known credentials. Keep a test server bound to 127.0.0.1.

1. Build the production server as in the README and run it with local test environment variables. From the project root and a second shell with matching APP_URL and SETUP_TOKEN run node tests/service.mjs.
2. Restart only Node, keep the same database and run node tests/service.mjs restart. This verifies persistence of the edit. Backup recovery requires a separate drill.
3. In mobile run flutter pub get, flutter analyze and flutter test. Linux runners need libsqlite3.so, typically supplied by libsqlite3-dev. To run the separate live API test use TEST_CALENDAR_URL=http://127.0.0.1:38731 flutter test test/service_test.dart before the browser seed changes the data.
4. Back at the root run the commands below. Playwright takes screenshots and simulates a dropped connection. Set CHROMIUM_PATH to an installed executable if necessary. The test creates a December 2026 fixture. OUTPUT_DIR must exist.

   ~~~sh
   npm ci --prefix tests --ignore-scripts
   tests/node_modules/.bin/playwright install chromium
   mkdir -p test-output
   OUTPUT_DIR=test-output node tests/browser.mjs
   ~~~

5. On a Docker host run the CI workflow's isolated Compose configuration as a separate project. Test the external proxy separately. Check that the root and /.well-known/caldav discovery do not return HTML to a PROPFIND client. Verify the public Location header, authorization and request bodies. Use a disposable Thunderbird profile to round-trip one event and one recurring exception through all three clients.
6. On Android verify offline opening after force-stop, day/month gestures, offline creation, time zone changes, delayed and denied alarms, rescheduling after reboot and retries on reconnect. Test a signed build separately before distribution.

## Data and backups

Use the PostgreSQL dump tool from the matching database image. Never treat a zip of the source as a backup of events. Protect the backup as private data. It includes upstream feed URLs. Preserve the environment file separately and restrict access.

~~~sh
umask 077
docker compose exec -T postgres pg_dump -U kalendae -d kalendae -Fc > kalendae.dump
docker compose exec -T postgres pg_restore --list < kalendae.dump
~~~

Rehearse restoration in a different Compose project on a separate test network and a new volume. Use a new empty database, keep the app stopped and keep real clients disconnected. The following commands assume that isolated project.

~~~sh
docker compose -p kalendae-rehearsal up -d --wait postgres
docker compose -p kalendae-rehearsal exec -T postgres pg_restore --exit-on-error --no-owner -U kalendae -d kalendae < kalendae.dump
~~~

Before restarting a restored instance review privileged accounts and invalidate old sessions and feed tokens. A restore may resurrect previously revoked access. Do not point existing clients at a rehearsal server. Check recurring events, private versus shared calendars and revision history. Re-enroll clients after preserving any unsent work. This version has no automatic restore-epoch detection.

Before an upgrade take and test a backup. Pin your current checkout and container image. Check schema compatibility in an isolated copy. Avoid PostgreSQL major changes without a separate migration. Keep the old volume intact. Roll back by switching to the verified pre-upgrade data copy and matching application version. No automated downgrade procedure has been tested.
