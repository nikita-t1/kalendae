#!/usr/bin/env bash
# Check launcher options and rendered Compose bindings without starting services.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp start-local.sh compose.local.yaml "$work/"
cd "$work"
export REAL_DOCKER
REAL_DOCKER=$(command -v docker)
export PATH="$work:$PATH"
cat > docker <<'DOCKER'
#!/usr/bin/env bash
set -eu
if [[ "$*" == "compose version" ]]; then exit 0; fi
[[ "${*: -2}" == "up --build" ]] || exit 1
exec "$REAL_DOCKER" "${@:1:$#-2}" config --format json > config.json
DOCKER
cat > ip <<'IP'
#!/usr/bin/env bash
echo "default via 192.168.1.1 dev eth0 src ${TEST_ADDRESS:-192.168.1.50} metric 100"
echo 'default via 10.1.2.1 dev wlan0 src 10.1.2.3 metric 600'
IP
cat > git <<'GIT'
#!/usr/bin/env bash
[[ "$*" == "rev-parse --short HEAD" ]] || exit 1
echo abc1234
GIT
chmod +x docker ip git
for address in 0.0.0.0 127.0.0.1 8.8.8.8 172.32.0.1 10.1.2.256 192.168.01.2 localhost '10.1.2.3:1234'; do
  if bash start-local.sh --lan "$address" >/dev/null 2>&1; then
    echo "Unexpectedly accepted $address" >&2
    exit 1
  fi
done
if TEST_ADDRESS=203.0.113.1 bash start-local.sh --lan >/dev/null 2>&1; then exit 1; fi
[[ ! -e .kalendae-local ]]
check() {
  local host="$1"
  shift
  ALLOW_LAN_HTTP=true KALENDAE_LOCAL_HOST=0.0.0.0 bash start-local.sh "$@" > output
  grep -Fq "http://$host:3000" output
  if [[ "$host" != 127.0.0.1 ]] && grep -Fqf .kalendae-local/setup output; then
    echo 'LAN mode printed the setup token' >&2
    exit 1
  fi
  python3 - "$host" <<'PY'
import json, sys
host = sys.argv[1]
services = json.load(open('config.json'))['services']
assert not services['postgres'].get('ports')
app = services['kalendae']
assert app['build']['args']['KALENDAE_REVISION'] == 'abc1234'
port, = app['ports']
assert port['host_ip'] == host and str(port['published']) == '3000' and port['target'] == 3000
assert app['environment']['APP_URL'] == f'http://{host}:3000'
assert app['environment']['ALLOW_LAN_HTTP'] == ('false' if host == '127.0.0.1' else 'true')
PY
}
check 127.0.0.1
check 192.168.1.50 --docker --lan
check 10.1.2.3 --lan 10.1.2.3 --docker
check 172.31.255.254 --lan 172.31.255.254
echo 'Local launcher and Compose binding checks passed.'
