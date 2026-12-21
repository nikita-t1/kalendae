#!/usr/bin/env bash
# Operator recovery for the running Docker preview only.
set -euo pipefail
set +x
container=$(docker ps -q --filter label=com.docker.compose.project=kalendae-local \
  --filter label=com.docker.compose.service=kalendae)
if [[ -z "$container" || "$container" == *$'\n'* ]]; then
  echo 'Start one preview with bash start-local.sh --docker first.' >&2
  exit 1
fi
read -r -p 'Account name: ' account
IFS= read -rs -p 'New password (12–256 characters): ' password
echo
IFS= read -rs -p 'Confirm password: ' confirmation
echo
[[ "$password" == "$confirmation" ]] || { echo 'Passwords differ.' >&2; exit 1; }
printf '%s\n%s\n' "$account" "$password" | docker exec -i -w /app/.output/server "$container" node --input-type=module -e '
import { readFileSync } from "node:fs"
import { hash } from "@node-rs/argon2"
import pg from "pg"
const [name, password] = readFileSync(0, "utf8").split("\n")
if (password.length < 12 || password.length > 256) {
  console.error("Use 12–256 characters.")
  process.exit(1)
}
const db = new pg.Client()
await db.connect()
try {
  const digest = await hash(password, {memoryCost:19456, timeCost:2, parallelism:1})
  await db.query("BEGIN")
  await db.query("SELECT pg_advisory_xact_lock(892272)")
  const result = await db.query("UPDATE accounts SET password=$1 WHERE name=$2 AND NOT disabled RETURNING id", [digest, name.toLowerCase()])
  if (!result.rowCount) throw Error("Unknown or disabled account")
  await db.query("DELETE FROM sessions WHERE user_id=$1 AND kind<>$2", [result.rows[0].id, "dav"])
  await db.query("COMMIT")
  console.log("Password reset. Sign in again on web and Android.")
} catch {
  await db.query("ROLLBACK")
  console.error("Reset failed. Check the account name and database.")
  process.exitCode = 1
} finally {
  await db.end()
}'
