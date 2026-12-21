#!/usr/bin/env bash
# Install and start rootless user units. The check command only uses temporary files.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
mode="${1:---local}"
action="${2:-up}"
units="${XDG_CONFIG_HOME:-$HOME/.config}/containers/systemd/kalendae"
case "$mode" in
  --local) origin=http://127.0.0.1:3000 ;;
  --swag) origin="${APP_URL:-}" ;;
  *) echo 'Usage: bash start-quadlet.sh [--local|--swag] [up|stop|check|logs]' >&2; exit 1 ;;
esac
case "$action" in
  logs) exec journalctl --user -u kalendae.service -u kalendae-db.service -f ;;
  stop) exec systemctl --user stop kalendae.service kalendae-db.service ;;
  check|up) ;;
  *) echo 'Choose up, stop, check or logs.' >&2; exit 1 ;;
esac
if [[ "$mode" == --swag ]]; then
  [[ "$origin" =~ ^https://[a-zA-Z0-9.-]+(:[0-9]+)?$ ]] || { echo 'Set APP_URL to the HTTPS origin without a trailing slash.' >&2; exit 1; }
  [[ "${SWAG_NETWORK:-}" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]] || { echo 'Set SWAG_NETWORK to the existing Podman proxy network.' >&2; exit 1; }
fi

render_units() {
  local dir="$1"
  install -m 600 deploy/quadlet/kalendae-{private.network,pg.volume,db.container} "$dir/"
  if [[ "$mode" == --swag ]]; then
    sed -e '/^PublishPort=/d' -e "s/^Network=kalendae-front.network$/Network=$SWAG_NETWORK/" deploy/quadlet/kalendae.container >"$dir/kalendae.container"
  else
    install -m 600 deploy/quadlet/kalendae{.container,-front.network} "$dir/"
  fi
}
if [[ "$action" == check ]]; then
  dir=$(mktemp -d)
  trap 'rm -rf -- "$dir"' EXIT
  render_units "$dir"
  for generator in "${QUADLET_GENERATOR:-}" /usr/libexec/podman/quadlet /usr/lib/podman/quadlet /usr/lib/systemd/system-generators/podman-system-generator; do
    if [[ -x "$generator" ]]; then
      QUADLET_UNIT_DIRS="$dir" "$generator" -user -dryrun > "$dir/result"
      grep -q '^---kalendae.service---' "$dir/result"
      grep -q '^---kalendae-db.service---' "$dir/result"
      if [[ "$mode" == --swag ]]; then
        grep -Fq -- "--network $SWAG_NETWORK" "$dir/result"
        if grep -q -- '--publish' "$dir/result"; then exit 1; fi
      else
        grep -q -- '--publish 127.0.0.1:3000:3000' "$dir/result"
      fi
      echo 'Quadlet generated the database and application services.'
      exit 0
    fi
  done
  echo 'Set QUADLET_GENERATOR to the installed quadlet binary.' >&2
  exit 1
fi

if (( EUID == 0 )); then echo 'Run as your regular user for rootless Quadlet.' >&2; exit 1; fi
if [[ -e "$units" && ! -f "$units/.managed" ]]; then
  echo "Existing unmanaged directory at $units. Leaving it unchanged." >&2; exit 1
fi
if [[ -f "$units/.managed" && "$(cat "$units/.managed")" != "$mode $origin" ]]; then
  echo 'A different origin is already installed. Use a separate Podman account or migrate it first.' >&2; exit 1
fi
if [[ "$mode" == --swag ]]; then podman network exists "$SWAG_NETWORK" || { echo 'Missing SWAG network.' >&2; exit 1; }; fi
systemctl --user show-environment >/dev/null
if [[ ! -e "$units" ]]; then
  for name in kalendae kalendae-db; do
    if podman container exists "$name" || systemctl --user cat "$name.service" >/dev/null 2>&1; then
      echo "Name already in use: $name" >&2; exit 1
    fi
  done
  if podman volume exists systemd-kalendae-pg; then
    echo 'Existing PostgreSQL volume found. Restore its matching unit directory first.' >&2; exit 1
  fi
fi
podman build -t localhost/kalendae:quadlet -f Dockerfile .
if [[ ! -e "$units" ]]; then
  mkdir -p "$units"
  token() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }
  dbpass=$(token)
  printf 'POSTGRES_PASSWORD=%s\n' "$dbpass" > "$units/kalendae-db.env"
  printf 'PGPASSWORD=%s\nAPP_URL=%s\nSETUP_TOKEN=%s\nTZ=Europe/Berlin\n' "$dbpass" "$origin" "$(token)" > "$units/kalendae-app.env"
  printf '%s %s\n' "$mode" "$origin" > "$units/.managed"
fi
[[ -s "$units/kalendae-app.env" && -s "$units/kalendae-db.env" ]] || { echo 'Restore both original environment files.' >&2; exit 1; }
render_units "$units"
systemctl --user daemon-reload
systemctl --user restart kalendae.service
echo "Open $origin when startup completes."
sed -n 's/^SETUP_TOKEN=/First launch setup token /p' "$units/kalendae-app.env"
