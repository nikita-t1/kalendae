#!/usr/bin/env bash
# Podman Compose. Only --swag attaches to the existing proxy network.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
mode="${1:---local}"
action="${2:-up}"
case "$mode" in
  --local)
    project=kalendae-podman-local
    envfile="$PWD/.kalendae-local/podman.env"
    mkdir -p .kalendae-local
    if [[ ! -f "$envfile" ]]; then
      if [[ "$action" != up && "$action" != check ]]; then echo "No previous local configuration." >&2; exit 1; fi
      token() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }
      ( set -C; printf 'APP_URL=http://127.0.0.1:3000\nDB_PASSWORD=%s\nSETUP_TOKEN=%s\n' "$(token)" "$(token)" > "$envfile" )
    fi
    override=compose.podman.local.yaml
    ;;
  --swag)
    project=kalendae-podman
    envfile="$PWD/.env"
    [[ -s "$envfile" ]] || { echo 'Configure .env from .env.example first.' >&2; exit 1; }
    override=compose.podman.swag.yaml
    ;;
  *) echo 'Usage: bash start-podman.sh [--local|--swag] [up|stop|check|logs]' >&2; exit 1 ;;
esac
unset APP_URL DB_PASSWORD SETUP_TOKEN SWAG_NETWORK TZ
if command -v podman-compose >/dev/null; then
  provider=(podman-compose)
else
  provider=(podman compose)
fi
compose=("${provider[@]}" --env-file "$envfile" -p "$project" -f compose.podman.yaml -f "$override")
case "$action" in
  up)
    if [[ "$mode" == --local ]]; then
      echo 'Open http://127.0.0.1:3000 after startup. First launch setup token'
      sed -n 's/^SETUP_TOKEN=//p' "$envfile"
    fi
    exec "${compose[@]}" up --build -d ;;
  stop) exec "${compose[@]}" stop ;;
  logs) exec "${compose[@]}" logs -f ;;
  check) "${compose[@]}" config >/dev/null; echo 'Compose configuration accepted.' ;;
  *) echo 'Choose up, stop, check or logs.' >&2; exit 1 ;;
esac
