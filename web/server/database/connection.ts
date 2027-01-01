import { migrate } from '../database/migrations'
import * as schema from '../database/schema'
import { allowedOrigin } from '../utils/origin'
import { Pool, type QueryResultRow } from 'pg'
import { drizzle } from 'drizzle-orm/node-postgres'
import { sql } from 'drizzle-orm'
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 10,
  connectionTimeoutMillis: 5000,
  statement_timeout: 15000,
})
pool.on('error', () => console.error('Database connection lost'))
export const db = drizzle(pool, { schema })
export type DB = Pick<
  typeof db,
  'execute' | 'insert' | 'update' | 'select' | 'delete'
>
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
  await write(migrate)
}

export async function checkDatabase() {
  await db.execute(sql`select 1`)
}
