#!/usr/bin/env bash
# Launch a local Kalendae preview without SWAG, TLS, or an existing database.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
KALENDAE_REVISION=$(git rev-parse --short HEAD 2>/dev/null || true)
export KALENDAE_REVISION
state="$PWD/.kalendae-local"
usage() {
  echo 'Usage: bash start-local.sh [--native|--docker] [--lan [PRIVATE_IPV4]]' >&2
  exit 2
}
mode=auto
host=127.0.0.1
export ALLOW_LAN_HTTP=false
while (($#)); do
  case "$1" in
    --native|--docker)
      [[ "$mode" == auto ]] || usage
      mode="$1"
      ;;
    --lan)
      [[ "$ALLOW_LAN_HTTP" == false ]] || usage
      export ALLOW_LAN_HTTP=true
      if (($# > 1)) && [[ "$2" != --* ]]; then
        shift
        host="$1"
      else
        # Use the preferred default route, never a wildcard or all interfaces.
        host=$(ip -4 route show default 2>/dev/null |
          awk 'NR == 1 {for (i=1;i<NF;i++) if ($i=="src") print $(i+1)}' || true)
      fi
      ;;
    *) usage ;;
  esac
  shift
done
if [[ "$ALLOW_LAN_HTTP" == true ]]; then
  octet='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'
  if ! [[ "$host" =~ ^(10\.$octet|172\.(1[6-9]|2[0-9]|3[01])|192\.168)\.$octet\.$octet$ ]]; then
    echo 'Use --lan with this computer’s private IPv4 address, e.g. --lan 192.168.1.50.' >&2
    exit 2
  fi
  echo 'LAN HTTP exposes credentials and calendar data. Use disposable accounts on an isolated network.' >&2
fi
export APP_URL="http://$host:3000"

docker_ready() {
  command -v docker >/dev/null && docker compose version >/dev/null 2>&1
}
if [[ "$mode" == auto ]]; then
  if docker_ready; then mode=--docker; else mode=--native; fi
fi
case "$mode" in
  --native)
    if [[ "$(uname -s)-$(uname -m)" != Linux-x86_64 || $EUID == 0 ]] ||
       ! command -v npm >/dev/null || ! node -e 'process.exit(+process.versions.node.split(".")[0] < 24 ? 1 : 0)' 2>/dev/null; then
      echo 'Use Docker Compose v2, or run as a regular Linux x86-64 user with Node 24 and npm.' >&2
      exit 1
    fi
    ;;
  --docker)
    docker_ready || { echo 'Docker Compose v2 is required for --docker.' >&2; exit 1; }
    ;;
esac
mkdir -p "$state"
for file in setup password; do
  if [[ ! -s "$state/$file" ]]; then
    od -An -N32 -tx1 /dev/urandom | tr -d ' \n' >"$state/$file"
    printf '\n' >>"$state/$file"
  fi
done
read -r setup <"$state/setup"
read -r password <"$state/password"
[[ ${#setup} == 64 && ${#password} == 64 ]] || { echo 'Invalid local secret files' >&2; exit 1; }

show_help() {
  if [[ "$ALLOW_LAN_HTTP" == true ]]; then
    echo "Android server: $APP_URL — select Allow local HTTP for testing."
    echo 'For browser setup and offline features, restart without --lan. Use Ctrl+C to stop.'
  else
    echo "Open $APP_URL once Nuxt is listening. Use Ctrl+C to stop."
    echo "First visit only: copy the setup token below, then choose a test username and password."
    echo "$setup"
  fi
}
if [[ "$mode" == --docker ]]; then
  export KALENDAE_LOCAL_HOST="$host"
  export KALENDAE_LOCAL_DB_PASSWORD="$password" KALENDAE_LOCAL_SETUP_TOKEN="$setup"
  show_help
  exec docker compose --env-file /dev/null -p kalendae-local -f compose.local.yaml up --build
fi

export NUXT_TELEMETRY_DISABLED=1
pg="$PWD/deploy/local/node_modules/@embedded-postgres/linux-x64"
if [[ ! -x "$pg/native/bin/pg_ctl" || ! -e "$pg/native/lib/libicudata.so.60" ]]; then
  npm ci --prefix deploy/local --ignore-scripts --no-audit --no-fund
  node "$pg/scripts/hydrate-symlinks.js"
fi
marker=web/.output/.kalendae-revision
if [[ ! -s web/.output/server/index.mjs || ! -f "$marker" || $(<"$marker") != "$KALENDAE_REVISION" ]]; then
  (cd web && npm ci --ignore-scripts --no-audit --no-fund && npm run build)
  printf '%s\n' "$KALENDAE_REVISION" > "$marker"
fi
# Always isolate preview data from DATABASE_URL or libpq settings in the caller's shell.
unset DATABASE_URL PGHOSTADDR PGSERVICE PGSERVICEFILE PGOPTIONS PGSSLMODE
export PGHOST=127.0.0.1 PGPORT=38341 PGDATABASE=postgres PGUSER=kalendae PGPASSWORD="$password"
pg_tool() {
  local bin="$1"
  shift
  LD_LIBRARY_PATH="$pg/native/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$pg/native/bin/$bin" "$@"
}
db="$state/pgdata"
if [[ ! -s "$db/PG_VERSION" ]]; then
  pg_tool initdb -D "$db" -U kalendae --auth-host=scram-sha-256 --auth-local=reject \
    --pwfile="$state/password" --locale=C --encoding=UTF8 >/dev/null
fi
pg_tool pg_ctl -D "$db" -l "$state/postgres.log" -o "-h 127.0.0.1 -p $PGPORT -k ''" -w start
cleanup_preview() {
  if [[ -n "${server_pid:-}" ]]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  pg_tool pg_ctl -D "$db" -m fast -w stop
}
trap cleanup_preview EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export SETUP_TOKEN="$setup" HOST="$host" PORT=3000 NITRO_HOST="$host" NITRO_PORT=3000 NODE_ENV=production
show_help
node web/.output/server/index.mjs &
server_pid=$!
wait "$server_pid"
