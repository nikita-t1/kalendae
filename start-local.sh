#!/usr/bin/env bash
# Launch a local Kalendae preview without SWAG, TLS, or an existing database.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
state="$PWD/.kalendae-local"
export APP_URL=http://127.0.0.1:3000
mode="${1:-auto}"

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
  *) echo 'Usage: bash start-local.sh [--native|--docker]' >&2; exit 1 ;;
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
  echo "Open $APP_URL once Nuxt is listening. Use Ctrl+C to stop."
  echo "First visit only: copy the setup token below, then choose a test username and password."
  echo "$setup"
}
if [[ "$mode" == --docker ]]; then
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
if [[ ! -s web/.output/server/index.mjs ]]; then
  (cd web && npm ci --ignore-scripts --no-audit --no-fund && npm run build)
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
export SETUP_TOKEN="$setup" HOST=127.0.0.1 PORT=3000 NITRO_HOST=127.0.0.1 NITRO_PORT=3000 NODE_ENV=production
show_help
node web/.output/server/index.mjs &
server_pid=$!
wait "$server_pid"
