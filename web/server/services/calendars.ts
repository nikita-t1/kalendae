import {
  access,
  color,
  db,
  fail,
  id,
  many,
  one,
  uuid,
  write,
} from '../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { combine } from '../../shared/calendar'
import { type Payload, type User } from '../utils/api'

export async function saveCalendar(user: User, payload: Payload) {
  return write(async (q) => {
    const name = z.string().trim().min(1).max(100).parse(payload.name),
      hex = color.parse(payload.color)
    if (payload.id) {
      const calendarId = id.parse(payload.id)
      await access(q, user.id, calendarId, 'owner')
      return one(
        q,
        sql`update calendars set name=${name},color=${hex} where id=${calendarId} returning *`,
      )
    }
    return one(
      q,
      sql`insert into calendars(id,owner,name,color) values(${uuid()},${user.id},${name},${hex}) returning *`,
    )
  })
}

export async function readHistory(user: User, resourceId: unknown) {
  const r = await one<{ id: string; cal: string }>(
    db,
    sql`select * from resources where id=${id.parse(resourceId)}`,
  )
  if (!r) fail(404, 'Unknown event')
  await access(db, user.id, r.cal, 'editor')
  return many(
    db,
    sql`select rev,at,ics from history where resource=${r.id} order by rev desc`,
  )
}

export async function exportCalendar(user: User, resourceId: unknown) {
  const c = await access(db, user.id, id.parse(resourceId))
  return {
    name: c.name,
    ics: combine(
      await many(
        db,
        sql`select ics from resources where cal=${c.id} and deleted is null`,
      ),
    ),
  }
}
