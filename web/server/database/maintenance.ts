import { sql } from 'drizzle-orm'
import { write, type DB } from './connection'
import * as schema from './schema'
export function recordActivity(q: DB, user: string, action: string, kind = '') {
  return q
    .insert(schema.securityActivity)
    .values({ userId: user, action, kind })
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
