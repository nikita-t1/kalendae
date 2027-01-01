import type { readEvent } from '../../shared/calendar'
import { returning, type DB } from './connection'
import { sql } from 'drizzle-orm'

// Raw pg queries expose bigint revisions as decimal strings.
export type Resource = Omit<
  typeof import('../database/schema').resources.$inferSelect,
  'rev' | 'data' | 'deleted'
> & {
  rev: string
  deleted: string | null
  data: ReturnType<typeof readEvent>['data']
}
// The caller owns authorization, UID validation and the surrounding write transaction.
export async function persistResource(
  q: DB,
  actor: string,
  cal: string,
  resource: string,
  href: string,
  old: Resource | null | undefined,
  event: ReturnType<typeof readEvent> | null,
) {
  const { rev } = await returning<{ rev: string }>(
    q,
    sql`insert into journal(cal,resource,href,removed,actor) values(${cal},${resource},${href},${!event},${actor}) returning rev`,
  )
  await q.execute(sql`update calendars set rev=${rev} where id=${cal}`)
  await q.execute(sql`insert into inbox(recipient, rev) select who, ${rev} from
    (select owner as who from calendars where id=${cal} union select who from members where cal=${cal}) recipients
    where who<>${actor}`)
  if (old) {
    if (!old.deleted)
      await q.execute(
        sql`insert into history values(${old.rev},${old.id},${old.ics},now())`,
      )
    if (!event)
      return returning<Resource>(
        q,
        sql`update resources set rev=${rev},deleted=now() where id=${resource} returning *`,
      )
    return returning<Resource>(
      q,
      sql`update resources set rev=${rev},deleted=null,ics=${event.ics},data=${JSON.stringify(event.data)} where id=${resource} returning *`,
    )
  }
  return returning<Resource>(
    q,
    sql`insert into resources(id,cal,href,uid,ics,data,rev) values(${resource},${cal},${href},${event!.uid},${event!.ics},${JSON.stringify(event!.data)},${rev}) returning *`,
  )
}
