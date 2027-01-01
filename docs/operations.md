# Development tests and operations

## Regenerating clients and translations

Edit `web/public/openapi.json` with its corresponding method-specific Nitro route. From the repository root, run the following with web dependencies installed and Dart and Flutter on PATH.

~~~bash
(cd web && npm run generate:api)
node scripts/generate-mobile.mjs
(cd mobile && flutter gen-l10n)
~~~

Commit the generated TypeScript and Dart API clients. Flutter regenerates its localization helpers from `mobile/lib/l10n/app_*.arb` during the build. Vue messages live in `web/app/locales/`. Use `npm run format` in `web/` to format application code before linting.

## Reproduce the checks

Use a fresh throwaway database. The test scripts create users, write and delete events, generate credentials and revoke shares. Run only on a loopback test origin with no personal data. The scripts intentionally use known credentials. Keep a test server bound to 127.0.0.1.

### Start a disposable test instance

Use Node 24 and a fresh empty database. The committed [workflow](../.github/workflows/checks.yml) illustrates an isolated PostgreSQL 17 Compose job. Keep the production app and test database separate. The native preview launcher uses its own database and credentials. Do not direct this suite at a running preview containing any data you want to keep.

From the repository root, set DATABASE_URL in the environment to the dedicated test database. Verify that database independently. Keep the same shell for the commands below so that the generated token stays available. Confirm that the test port is unused. Adjust it consistently if needed.

~~~bash
: "${DATABASE_URL:?Set a disposable PostgreSQL connection first}"
export APP_URL=http://127.0.0.1:38731
export HOST=127.0.0.1 PORT=38731 NITRO_HOST=127.0.0.1 NITRO_PORT=38731
export SETUP_TOKEN="$(openssl rand -hex 32)"
mkdir -p test-output
(cd web && npm ci --ignore-scripts && npm run check && npm run lint && npm test && npm run build)
npm ci --prefix tests --ignore-scripts
tests/node_modules/.bin/playwright install chromium
~~~

Stop on a failed build or setup command. If using an installed Chromium, set CHROMIUM_PATH to its executable and skip the browser installation. Start the server and confirm it is healthy before seeding.

~~~bash
node web/.output/server/index.mjs >test-output/server.log 2>&1 &
server_pid=$!
curl --retry 12 --retry-connrefused --retry-delay 1 -fsS "$APP_URL/health"
~~~

The response must contain `"ready":true`. Confirm the process is the one just started. Check the server log for port or database failures. The tests mutate the database. Start again with fresh disposable data after a failed partial seed.

### Preserve this test order

1. Run `node tests/service.mjs` once. It checks setup and accounts, writes, access, recovery, feeds, holidays, DAV and credential revocation.
2. Restart only the test Node process. Keep the same database and environment. The restart assertion expects the edited test event.

   ~~~bash
   kill "$server_pid"
   wait "$server_pid" || true
   node web/.output/server/index.mjs >>test-output/server.log 2>&1 &
   server_pid=$!
   curl --retry 12 --retry-connrefused --retry-delay 1 -fsS "$APP_URL/health"
   node tests/service.mjs restart
   ~~~

3. From the root run the host Flutter suite and then the separate live API case. Linux needs a discoverable libsqlite3.so. The default suite skips the live case. Run it before Chromium modifies the seed. CI's independent Android job does not supply TEST_CALENDAR_URL.

   ~~~bash
   (cd mobile && flutter pub get && flutter analyze --no-pub && flutter test --no-pub)
   (cd mobile && TEST_CALENDAR_URL="$APP_URL" flutter test --no-pub test/service_test.dart)
   ~~~

4. Run `OUTPUT_DIR=test-output node tests/browser.mjs`. It changes the test events, exercises offline mode and takes screenshots. An ERR_INTERNET_DISCONNECTED message is expected during simulated offline use. Confirm the final assertions passed. Provider results are intercepted in Playwright. The additional handoff screenshots were captured with supplemental screenshot calls on the Info, forecast and collapsed week screens.
5. Stop the test server with `kill "$server_pid"`, then `wait "$server_pid" || true`. Stop the separate disposable database with its own supervisor. Keep private logs out of commits.

### Additional release checks

- Run `bash tests/local.sh` with Docker Compose and Python 3 to check launcher argument handling, route selection and port mappings without starting services. For a separate [phone test](../README.md#local-android-testing), use an isolated LAN and disposable data. Verify the printed URL from the phone and confirm that PostgreSQL has no LAN listener. Never run the automated account fixtures against a LAN listener.
- Run [the Android build and device checks](../mobile/README.md). Check a reachable private IP and port with HTTP opted in, HTTP denial without opt-in, HTTPS login, offline changes, restart, calendar exports, notifications and OS save cancellation. A loopback host test cannot confirm Android network policy.
- On both clients verify a known place, no matches, a provider outage, reconnect and disabling weather. Check a six-week month near New Year starting on Sunday. Test ICS with multiple calendars, a long non-ASCII name, a recurring exception and a deleted item. Compare UIDs after import into a separate test calendar.
- On a disposable deployment verify PostgreSQL 17 and a real proxy. Confirm DAV discovery at the base URL and /.well-known/caldav, Location, authentication, PROPFIND, REPORT and conditional writes. Use a fresh Thunderbird profile. Record the client version, discovery method, permissions and event round trip. Manual /dav/ setup is a separate diagnostic.
- On a Podman host run `bash tests/podman.sh` before the runtime checks. See [the Podman guide](podman.md). Record evidence and remaining gaps against [the acceptance matrix](handoff/Verification.md).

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

Append each schema change to [the numbered migrations](../web/server/database/migrations.ts) and update the Drizzle schema in the same commit. Run `node --experimental-strip-types --test web/integration/migrations.test.ts` with PGHOST set to 127.0.0.1 and PGPORT, PGDATABASE, PGUSER and PGPASSWORD pointing to disposable PostgreSQL. CI also runs these checks. Each case creates a private schema and rolls back.

Before an upgrade take and test a backup. Pin your current checkout and container image. Check schema compatibility in an isolated copy. Avoid PostgreSQL major changes without a separate migration. Keep the old volume intact. Roll back by switching to the verified pre-upgrade data copy and matching application version. No automated downgrade procedure has been tested.

## Recover a forgotten password in the Docker preview

From the repository root, start the existing Docker preview with `bash start-local.sh --docker` on loopback. In a second terminal in the same folder, run `bash reset-local-password.sh`. Enter the account name and type the new password twice at the hidden prompts. This command requires Docker operator access and targets the running `kalendae-local` app container. It updates one enabled account and signs out its browser and Android sessions. It preserves calendar data, app passwords and subscription links. Review those grants separately if you suspect account compromise.

Sign back in using the same account and origin on devices with pending changes. Keep local storage intact. Stop the preview before switching back to LAN mode.
