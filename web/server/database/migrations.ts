import { sql } from 'drizzle-orm'
import { migrations } from './schema.ts'
import type { DB } from '../utils/store'

// Append only. Versions 1–7 also identify the original preview installations.
export const upgrades = [
  {
    version: 1,
    apply: sql`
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
  `,
  },
  {
    version: 2,
    apply: sql`
    CREATE TABLE IF NOT EXISTS sources(cal uuid primary key references calendars, config jsonb not null, checked timestamptz default now(), failed boolean default false);
  `,
  },
  {
    version: 3,
    apply: sql`
    CREATE TABLE IF NOT EXISTS inbox (recipient uuid references accounts, rev bigint references journal on delete cascade, primary key(recipient,rev));
  `,
  },
  {
    version: 4,
    apply: sql`
    ALTER TABLE accounts ADD COLUMN IF NOT EXISTS display_name text NOT NULL DEFAULT '';
    ALTER TABLE accounts ADD COLUMN IF NOT EXISTS avatar_color text NOT NULL DEFAULT '#3F51B5';
  `,
  },
  {
    version: 5,
    apply: sql`
    ALTER TABLE accounts ADD COLUMN IF NOT EXISTS preferences jsonb;
  `,
  },
  {
    version: 6,
    apply: sql`
    ALTER TABLE sessions ADD COLUMN IF NOT EXISTS created timestamptz;
    ALTER TABLE sessions ADD COLUMN IF NOT EXISTS seen timestamptz;
  `,
  },
  {
    version: 7,
    apply: sql`
    CREATE TABLE IF NOT EXISTS security_activity(id bigserial primary key,user_id uuid not null references accounts,action text not null,kind text not null,at timestamptz not null default now());
    CREATE INDEX IF NOT EXISTS activity_user_time ON security_activity(user_id,at);
  `,
  },
] as const

// Invoked inside the same advisory-locked transaction as the receipts.
export async function migrate(q: DB) {
  await q.execute(
    sql`CREATE TABLE IF NOT EXISTS migrations (v int primary key)`,
  )
  const recorded = await q.select().from(migrations).orderBy(migrations.v)
  if (recorded.some(({ v }, i) => upgrades[i]?.version !== v))
    throw Error('Unsupported or incomplete migration history')
  const pending = upgrades.slice(recorded.length)
  for (const migration of pending) {
    await q.execute(migration.apply)
    await q.insert(migrations).values({ v: migration.version })
  }
  return pending.map((step) => step.version)
}
