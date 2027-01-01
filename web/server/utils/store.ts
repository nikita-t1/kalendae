import * as schema from '../database/schema'
import { allowedOrigin } from './origin'
import { Pool, type QueryResultRow } from 'pg'
import { drizzle } from 'drizzle-orm/node-postgres'
import { sql } from 'drizzle-orm'
import { createHash, randomBytes, randomUUID } from 'node:crypto'
import { hash, verify } from '@node-rs/argon2'
import type { H3Event } from 'h3'
import { z } from 'zod'
export const uuid = () => randomUUID() as string
export const token = () => randomBytes(32).toString('base64url')
export const digest = (s: string) =>
  createHash('sha256').update(s).digest('hex')
export const id = z.string().uuid()
export const loginName = z
  .string()
  .trim()
  .toLowerCase()
  .regex(/^[a-z0-9][a-z0-9_.-]{1,63}$/)
export const color = z.string().regex(/^#[0-9a-f]{6}$/i)
export function fail(statusCode: number, statusMessage: string): never {
  throw createError({ statusCode, statusMessage })
}
export const origin = () =>
  new URL(process.env.APP_URL || 'http://localhost:3000').origin
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 10,
  connectionTimeoutMillis: 5000,
  statement_timeout: 15000,
})
pool.on('error', () => console.error('Database connection lost'))
export const db = drizzle(pool, { schema })
export type DB = Pick<typeof db, 'execute'>
export async function many<T extends QueryResultRow = Record<string, unknown>>(
  q: DB,
  query: ReturnType<typeof sql>,
) {
  return (await q.execute<T>(query)).rows
}
export async function one<T extends QueryResultRow = Record<string, unknown>>(
  q: DB,
  query: ReturnType<typeof sql>,
) {
  return (await many<T>(q, query))[0]
}
export async function returning<T extends QueryResultRow>(
  q: DB,
  query: ReturnType<typeof sql>,
) {
  const row = await one<T>(q, query)
  if (!row) throw Error('Expected a returned row')
  return row
}
export function write<T>(fn: (q: DB) => Promise<T>) {
  return db.transaction(async (q) => {
    // Serialize household writes so journal positions follow commit order.
    await q.execute(sql`select pg_advisory_xact_lock(892272)`)
    return fn(q)
  })
}
export async function init() {
  if (
    !process.env.APP_URL ||
    (!process.env.DATABASE_URL && !process.env.PGHOST)
  )
    throw Error('Configure APP_URL and PostgreSQL')
  const url = new URL(process.env.APP_URL)
  if (!allowedOrigin(url, process.env.ALLOW_LAN_HTTP === 'true'))
    throw Error(
      'Use HTTPS or explicitly enable ALLOW_LAN_HTTP for a private test IP',
    )
  await write(async (q) => {
    await q.execute(
      sql.raw(`
 CREATE TABLE IF NOT EXISTS migrations (v int primary key);
 CREATE TABLE IF NOT EXISTS accounts (id uuid primary key, name text unique not null, password text not null, admin boolean default false, disabled boolean default false);
 CREATE TABLE IF NOT EXISTS sessions (key text primary key, user_id uuid references accounts not null, kind text not null, label text not null, expires timestamptz not null);
 CREATE TABLE IF NOT EXISTS calendars (id uuid primary key, owner uuid references accounts not null, name text not null, color text not null, rev bigint default 0);
 CREATE TABLE IF NOT EXISTS members (cal uuid references calendars, who uuid references accounts, role text check(role in ('viewer','editor')), primary key(cal,who));
 CREATE TABLE IF NOT EXISTS feeds (key text primary key, cal uuid references calendars not null, created timestamptz default now());
 CREATE TABLE IF NOT EXISTS resources (id uuid primary key, cal uuid references calendars not null, href text not null, uid text not null, ics text not null, data jsonb not null, rev bigint not null, deleted timestamptz, unique(cal,href),unique(cal,uid));
 CREATE TABLE IF NOT EXISTS journal (rev bigserial primary key, cal uuid references calendars not null, resource uuid not null, href text not null, removed bool not null, actor uuid references accounts, at timestamptz default now());
 CREATE INDEX IF NOT EXISTS journal_cal ON journal(cal,rev);
 CREATE TABLE IF NOT EXISTS history (rev bigint primary key, resource uuid not null, ics text not null, at timestamptz default now());
 CREATE TABLE IF NOT EXISTS receipts (actor uuid, op uuid, resource uuid not null, primary key(actor,op));
 CREATE TABLE IF NOT EXISTS sources(cal uuid primary key references calendars, config jsonb not null, checked timestamptz default now(), failed boolean default false);
 CREATE TABLE IF NOT EXISTS inbox (recipient uuid references accounts, rev bigint references journal on delete cascade, primary key(recipient,rev));
 INSERT INTO migrations VALUES(1),(2),(3) ON CONFLICT DO NOTHING;
 DO $profile$
 BEGIN
   IF NOT EXISTS (SELECT 1 FROM migrations WHERE v = 4) THEN
     ALTER TABLE accounts ADD COLUMN IF NOT EXISTS display_name text NOT NULL DEFAULT '';
     ALTER TABLE accounts ADD COLUMN IF NOT EXISTS avatar_color text NOT NULL DEFAULT '#3F51B5';
     INSERT INTO migrations VALUES(4);
   END IF;
 END
 $profile$;
 ALTER TABLE accounts ADD COLUMN IF NOT EXISTS preferences jsonb;
 INSERT INTO migrations VALUES(5) ON CONFLICT DO NOTHING;
 ALTER TABLE sessions ADD COLUMN IF NOT EXISTS created timestamptz;
 ALTER TABLE sessions ADD COLUMN IF NOT EXISTS seen timestamptz;
 INSERT INTO migrations VALUES(6) ON CONFLICT DO NOTHING;
 CREATE TABLE IF NOT EXISTS security_activity(id bigserial primary key,user_id uuid not null references accounts,action text not null,kind text not null,at timestamptz not null default now());
 CREATE INDEX IF NOT EXISTS activity_user_time ON security_activity(user_id,at);
 INSERT INTO migrations VALUES(7) ON CONFLICT DO NOTHING;
 `),
    )
  })
}
export function recordActivity(q: DB, user: string, action: string, kind = '') {
  return q.execute(
    sql`insert into security_activity(user_id,action,kind) values(${user},${action},${kind})`,
  )
}
export async function clean() {
  await write(async (q) => {
    await q.execute(
      sql`delete from security_activity where at<now()-interval '90 days'`,
    )
    await q.execute(sql`delete from sessions where expires<now()`)
    await q.execute(
      sql`delete from inbox where rev in (select rev from journal where at<now()-interval '30 days')`,
    )
    await q.execute(sql`delete from history where at<now()-interval '30 days'`)
    await q.execute(
      sql`delete from history where resource in (select id from resources where deleted<now()-interval '30 days')`,
    )
    await q.execute(
      sql`update resources set data='{}',ics='' where deleted<now()-interval '30 days' and ics<>''`,
    )
  })
}
const accountPassword = z.string().min(12).max(256)
function hashPassword(password: string) {
  return hash(password, { memoryCost: 19456, timeCost: 2, parallelism: 1 })
}
export async function changePassword(
  e: H3Event,
  user: { id: string; key: string },
  b: Record<string, unknown>,
) {
  limit(e)
  const current = z.string().max(256).parse(b.currentPassword)
  const next = accountPassword.parse(b.newPassword)
  const row = await one<{ password: string }>(
    db,
    sql`select password from accounts where id=${user.id} and not disabled`,
  )
  if (!row || !(await verify(row.password, current)))
    fail(403, 'Incorrect current password')
  const replacement = await hashPassword(next)
  return write(async (q) => {
    const changed = await one(
      q,
      sql`update accounts set password=${replacement}
      where id=${user.id} and password=${row.password} and not disabled
      and exists (select 1 from sessions where key=${user.key} and user_id=${user.id} and expires>now())
      returning id`,
    )
    if (!changed) fail(409, 'Sign in again')
    await recordActivity(q, user.id, 'passwordUpdated')
    await q.execute(
      sql`delete from sessions where user_id=${user.id} and key<>${user.key} and kind in ('web','mobile')`,
    )
    return { ok: true }
  })
}
export async function register(
  q: DB,
  b: Record<string, unknown>,
  admin = false,
) {
  const name = loginName.parse(b.name)
  const uid = uuid(),
    pass = await hashPassword(accountPassword.parse(b.password))
  await q.execute(
    sql`insert into accounts(id,name,password,admin) values(${uid},${name},${pass},${admin})`,
  )
  await q.execute(
    sql`insert into calendars(id,owner,name,color) values(${uuid()},${uid},'Personal','#4398EE')`,
  )
  return { id: uid, name, admin }
}
const failures = new Map<string, number[]>()
export function limit(e: H3Event) {
  const k = getRequestIP(e) || 'local',
    now = Date.now(),
    times = (failures.get(k) || []).filter((t) => t > now - 60000)
  if (times.length >= 30) fail(429, 'Try later')
  times.push(now)
  failures.set(k, times)
}
export async function login(e: H3Event, b: Record<string, unknown>) {
  limit(e)
  const name = loginName.parse(b.name)
  const a = await one<{
    id: string
    name: string
    admin: boolean
    password: string
  }>(db, sql`select * from accounts where name=${name} and not disabled`)
  const password = z.string().max(256).parse(b.password)
  if (!a || !(await verify(a.password, password))) {
    if (a)
      await recordActivity(db, a.id, 'loginFailed', b.mobile ? 'mobile' : 'web')
    fail(401, 'Invalid login')
  }
  return a
}
export async function issue(
  e: H3Event,
  user: { id: string; name: string; admin: boolean; password?: string },
  kind: 'dav' | 'mobile' | 'web',
  label: string,
) {
  const key = token()
  // A concurrent password reset must also invalidate an in-flight login.
  await write(async (q) => {
    if (
      user.password &&
      !(await one(
        q,
        sql`select id from accounts where id=${user.id} and password=${user.password} and not disabled`,
      ))
    )
      fail(401, 'Invalid login')
    await recordActivity(
      q,
      user.id,
      kind === 'dav' ? 'credentialAdded' : 'signedIn',
      kind,
    )
    await q.execute(
      sql`insert into sessions(key,user_id,kind,label,expires,created,seen) values(${digest(key)},${user.id},${kind},${label},now()+${kind === 'web' ? '30 days' : '365 days'}::interval,now(),now())`,
    )
  })
  if (kind === 'web')
    setCookie(e, 'kalendae', key, {
      httpOnly: true,
      secure: origin().startsWith('https:'),
      sameSite: 'lax',
      path: '/',
      maxAge: 2592000,
    })
  return {
    id: user.id,
    name: user.name,
    admin: user.admin,
    token: kind === 'web' ? undefined : key,
  }
}
export async function auth(e: H3Event, dav = false) {
  const h = getHeader(e, 'authorization') || ''
  const [name, pw] = Buffer.from(
    h.startsWith('Basic ') ? h.slice(6) : '',
    'base64',
  )
    .toString()
    .split(':')
  const bearer = h.startsWith('Bearer ')
  const key = dav ? pw : bearer ? h.slice(7) : getCookie(e, 'kalendae')
  const kind = dav ? 'dav' : bearer ? 'mobile' : 'web'
  const a =
    key &&
    (await one<{
      id: string
      name: string
      admin: boolean
      display_name: string
      avatar_color: string
      preferences: Record<string, unknown> | null
      key: string
    }>(
      db,
      sql`select a.id,a.name,a.admin,a.display_name,a.avatar_color,a.preferences,s.key from sessions s join accounts a on a.id=s.user_id where s.key=${digest(key)} and s.kind=${kind} and s.expires>now() and not a.disabled`,
    ))
  if (!a || (dav && a.name !== name?.toLowerCase())) {
    if (dav)
      setHeader(
        e,
        'www-authenticate',
        'Basic realm="kalendae", charset="UTF-8"',
      )
    fail(401, 'Sign in required')
  }
  await db.execute(
    sql`update sessions set seen=now() where key=${a.key} and (seen is null or seen<now()-interval '5 minutes')`,
  )
  return a
}
export function calendars(q: DB, user: string) {
  return many<{
    id: string
    owner: string
    name: string
    color: string
    rev: string
    role: string
    source: string | null
    checked: Date | null
    failed: boolean | null
  }>(
    q,
    sql`select c.*,s.checked,s.failed,s.config->>'type' as source,case when s.cal is not null then 'viewer' when c.owner=${user} then 'owner' else m.role end role from calendars c left join sources s on s.cal=c.id left join members m on m.cal=c.id and m.who=${user} where c.owner=${user} or m.who is not null order by c.name,c.id`,
  )
}
export async function access(
  q: DB,
  user: string,
  cal: string,
  required = 'viewer',
) {
  const c = (await calendars(q, user)).find((c) => c.id === id.parse(cal))
  if (!c) fail(404, 'Unknown calendar')
  if (
    (required === 'owner' && c.role !== 'owner') ||
    (required === 'editor' && c.role === 'viewer')
  )
    fail(403, 'Read only')
  return c
}
export async function body(e: H3Event) {
  const chunks: Buffer[] = []
  let size = 0
  for await (const chunk of e.node.req) {
    size += chunk.length
    if (size > 2_000_000) fail(413, 'Request too large')
    chunks.push(chunk)
  }
  return Buffer.concat(chunks).toString('utf8')
}
export function safeError(err: unknown): never {
  if (err instanceof z.ZodError || err instanceof SyntaxError)
    return fail(400, 'Invalid input')
  if (err instanceof Error && 'statusCode' in err) throw err
  const cause = err instanceof Error && err.cause ? err.cause : err
  const code =
    cause instanceof Error && 'code' in cause ? cause.code : undefined
  if (code === '23505') return fail(409, 'Already exists')
  console.error(
    'Internal failure',
    err instanceof Error ? err.name : 'Unknown',
    code,
  )
  return fail(500, 'Internal failure')
}
