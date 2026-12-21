# kalendae with Podman

Choose one method for a given installation. The local launcher, Docker Compose, Podman Compose and Quadlet each have their own storage. A change of method does not move calendars. Use a fresh browser profile for a new test installation to avoid mixing offline data from two servers on the same origin. Use test calendars until you have checked backup and recovery.

Both Podman modes build the same Nuxt image and keep PostgreSQL 17 off the host network. Local mode publishes the app only at [http://127.0.0.1:3000](http://127.0.0.1:3000). SWAG mode uses the existing Podman proxy network without publishing host ports. The browser, REST API, DAV and ICS all use the same origin.

## Podman Compose

Use an unprivileged user with Podman and a Compose provider. The script prefers podman-compose and otherwise calls podman compose. Run from the extracted directory.

~~~bash
bash start-podman.sh --local check
bash start-podman.sh
bash start-podman.sh --local logs
~~~

Open the local address after startup. On first visit use the setup token printed by the launcher and choose a username and password. The launcher creates .kalendae-local/podman.env with private credentials. Keep that file. Stop with the following command and reuse the start command to continue.

~~~bash
bash start-podman.sh --local stop
~~~

For a separate SWAG installation copy .env.example to .env only if you do not already have a configuration. Set APP_URL to the full HTTPS origin, SWAG_NETWORK to the real Podman network name, and DB_PASSWORD and SETUP_TOKEN to different random secrets. See [the main instructions](../README.md) for generation and first account setup. Restrict .env to the account running Podman.

~~~bash
bash start-podman.sh --swag check
bash start-podman.sh --swag up
bash start-podman.sh --swag logs
~~~

After setup remove SETUP_TOKEN from .env and run the same up command to recreate the app. Stop with bash start-podman.sh --swag stop. Keep the named volume and environment file together. Projects are kalendae-podman-local and kalendae-podman respectively.

## Rootless Quadlet

Use a regular Linux account with a running systemd user manager, cgroup v2 and a recent Podman with Quadlet. The supplied files were checked using the Podman 5.4.2 generator. Inspect the dry run without installing anything.

~~~bash
bash start-quadlet.sh --local check
~~~

To install for localhost, run the launcher below. This builds localhost/kalendae:quadlet, writes the units under the user's containers/systemd/kalendae configuration directory, reloads the user manager and starts kalendae.service. The database is a dependency and reports readiness via pg_isready. The application unit targets default.target for future user sessions.

~~~bash
bash start-quadlet.sh
systemctl --user status kalendae.service kalendae-db.service
curl -fsS http://127.0.0.1:3000/health
~~~

The default configuration path is ~/.config/containers/systemd/kalendae. If XDG_CONFIG_HOME is set, the path starts there. Keep kalendae-app.env and kalendae-db.env private and back them up together. After creating the administrator remove just the SETUP_TOKEN line from kalendae-app.env and run systemctl --user restart kalendae.service. A later run of the launcher rebuilds the image and refreshes its managed unit files while keeping both environment files. Change unit templates in deploy/quadlet to keep customizations across launcher runs.

For a fresh Quadlet installation behind SWAG choose the following commands **instead of** the local installation. Use a different account to run a second instance. Set the hostname and network to match your installation.

~~~bash
export APP_URL=https://kalendae.example.org
export SWAG_NETWORK=proxy
bash start-quadlet.sh --swag check
bash start-quadlet.sh --swag up
~~~

Use bash start-quadlet.sh --local logs to follow the journal and bash start-quadlet.sh --local stop to stop both services. In SWAG mode replace --local with --swag. Stop leaves the systemd user units installed. To keep them stopped on future logins, stop both services and move the managed unit directory outside the Quadlet search path before running systemctl --user daemon-reload. Preserve the environment files and the systemd-kalendae-pg volume. Continuous operation after logout depends on the host's user manager and lingering configuration. The launcher does not change host login policy.

## Proxy and data

SWAG must be able to resolve kalendae on the same Podman network, under the same Podman account. A Docker bridge with the same name is a different network. Use [the proxy example](../deploy/kalendae.subdomain.conf) and check that SWAG resolves Podman network names. If its resolver configuration targets Docker's embedded DNS, point the resolver at the DNS server shown in the SWAG container's /etc/resolv.conf. Test Nginx before reloading. Check the HTTPS health endpoint, the DAV discovery redirect and a disposable account before adding real clients.

For backups use the matching database tools inside the PostgreSQL container. Under Quadlet, a sample dump command is shown below. In Compose mode find the database container name with podman ps and substitute it for kalendae-db. Follow the [restore precautions](operations.md) with an isolated database.

~~~bash
umask 077
podman exec kalendae-db pg_dump -U kalendae -d kalendae -Fc > kalendae.dump
podman exec -i kalendae-db pg_restore --list < kalendae.dump
~~~

## Verification

Run bash tests/podman.sh with Python 3, PyYAML, Bash, a Compose provider and the Quadlet generator. It checks local and SWAG configurations without starting services or writing user units. Set QUADLET_GENERATOR if needed. The live container, systemd restart and SWAG tests remain outstanding.

## Alpha.5 networking and upgrade checks

The app image includes the weather handler and calendar download endpoint. Rebuild the app after importing source changes. Keep the existing deployment method, mode, project name, configuration and database volume. Back up first. Check the original container and volume names before restarting. Running a different launcher can bring up an empty database alongside the old one.

| Mode | Effective configuration |
|---|---|
| Podman Compose local | `.kalendae-local/podman.env`, port 3000 on host loopback |
| Podman Compose SWAG | `.env`, proxy network and configured HTTPS APP_URL |
| Quadlet local or SWAG | Managed user units and separate application/database environment files. Inspect them before a change of mode. |

The base `compose.podman.yaml` passes `ALLOW_LAN_HTTP` through with a false default. Leave it disabled for SWAG. Local mode binds loopback and sets a loopback APP_URL. The variable alone cannot expose this service to a phone. Quadlet has no LAN mode switch. Use the [Android test notes](../mobile/README.md#connect-a-test-device) for an already reachable private test server. Keep database access private in every configuration.

For weather, the application needs DNS and outbound HTTPS to the two Open-Meteo hosts listed in the [main guide](../README.md#calendar-display-and-export). The phone and browser contact the application. An unavailable weather provider should leave the calendar functional. Verify `/health`, signed-in calendar access, one named ICS download and opt-in weather separately. A healthy database cannot establish that the weather provider is reachable.

Earlier Compose parsing and generator checks covered the pre-alpha.5 templates. Re-run the configuration tests on your host and record the Podman and provider versions. The current [status](status.md) distinguishes those checks from running containers.
