import { fail } from '../utils/http'
import { db, write } from '../database/connection'
import { color, id, uuid } from '../utils/identifiers'
import { access } from './permissions'
import { calendars, resources, history } from '../database/schema'
import { eq, desc, isNull, and, sql } from 'drizzle-orm'
import { z } from 'zod'
import { combine, splitCalendar } from '../../shared/calendar'
import { type Payload, type User } from '../utils/api'

export async function saveCalendar(user: User, payload: Payload) {
  return write(async (q) => {
    const name = z.string().trim().min(1).max(100).parse(payload.name),
      hex = color.parse(payload.color)
    const returning = {
      id: calendars.id,
      name: calendars.name,
      color: calendars.color,
      owner: calendars.owner,
      rev: sql<string>`${calendars.rev}::text`,
    }
    if (payload.id) {
      const calendarId = id.parse(payload.id)
      await access(q, user.id, calendarId, 'owner')
      const [updated] = await q
        .update(calendars)
        .set({ name, color: hex })
        .where(eq(calendars.id, calendarId))
        .returning(returning)
      return updated
    }
    const [created] = await q
      .insert(calendars)
      .values({ id: uuid(), owner: user.id, name, color: hex })
      .returning(returning)
    return created
  })
}

export async function readHistory(user: User, resourceId: unknown) {
  const [r] = await db
    .select({ id: resources.id, cal: resources.cal })
    .from(resources)
    .where(eq(resources.id, id.parse(resourceId)))
  if (!r) fail(404, 'Unknown event')
  await access(db, user.id, r.cal, 'editor')
  return db
    .select({
      rev: sql<string>`${history.rev}::text`,
      at: history.at,
      ics: history.ics,
    })
    .from(history)
    .where(eq(history.resource, r.id))
    .orderBy(desc(history.rev))
}

export async function exportCalendar(user: User, resourceId: unknown) {
  const c = await access(db, user.id, id.parse(resourceId))
  const rows = await db
    .select({ ics: resources.ics })
    .from(resources)
    .where(and(eq(resources.cal, c.id), isNull(resources.deleted)))
  return { name: c.name, ics: combine(rows) }
}

export async function previewImport(body: Payload) {
  if (typeof body.ics !== 'string') fail(400, 'Calendar required')
  try {
    return { events: splitCalendar(body.ics) }
  } catch {
    fail(400, 'Invalid or unsupported calendar')
  }
}
