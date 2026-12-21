#!/usr/bin/env bash
# Offline parsing checks with no running containers or changes to the host's user units.
set -euo pipefail
cd "$(dirname "$0")/.."
for script in start-{local,podman,quadlet}.sh; do bash -n "$script"; done
export APP_URL=https://kalendae.example.org SWAG_NETWORK=proxy
bash start-quadlet.sh --local check
bash start-quadlet.sh --swag check
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp start-podman.sh compose.podman*.yaml "$work/"
cd "$work"
printf 'DB_PASSWORD=test-only\nAPP_URL=%s\nSWAG_NETWORK=%s\n' "$APP_URL" "$SWAG_NETWORK" > .env
bash start-podman.sh --local check
bash start-podman.sh --swag check
if command -v podman-compose >/dev/null; then provider=(podman-compose); else provider=(podman compose); fi
unset APP_URL SWAG_NETWORK
for mode in local swag; do
  file=.env
  if [[ "$mode" == local ]]; then file=.kalendae-local/podman.env; fi
  "${provider[@]}" --env-file "$file" -p kalendae-test -f compose.podman.yaml -f "compose.podman.$mode.yaml" config > "$mode.yml"
done
python3 - <<'PY'
import yaml
for mode in ['local','swag']:
    cfg=yaml.safe_load(open(mode+'.yml'))
    app=cfg['services']['kalendae']
    pg=cfg['services']['postgres']
    assert not pg.get('ports')
    env=app['environment']
    assert env['PGPASSWORD'] and env['PGPASSWORD']==pg['environment']['POSTGRES_PASSWORD']
    if mode=='swag':
        assert not app.get('ports') and cfg['networks']['front']['external']
        assert env['APP_URL']=='https://kalendae.example.org'
    else:
        assert '127.0.0.1' in str(app['ports'])
        assert env['APP_URL']=='http://127.0.0.1:3000' and len(env['SETUP_TOKEN'])==64
print('Local and proxy network checks passed.')
PY
