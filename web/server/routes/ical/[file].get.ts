import { sql } from 'drizzle-orm'
import { combine } from '../../../shared/calendar'
export default defineEventHandler(async (e) => {
  const file = getRouterParam(e, 'file') || ''
  if (!file.endsWith('.ics')) return fail(404, 'Unknown feed')
  const feed = await one<{ cal: string }>(
    db,
    sql`select cal from feeds where key=${digest(file.slice(0, -4))}`,
  )
  if (!feed) return fail(404, 'Unknown feed')
  const ics = combine(
    await many(
      db,
      sql`select ics from resources where cal=${feed.cal} and deleted is null order by id`,
    ),
  )
  const tag = '"' + digest(ics) + '"'
  setHeader(e, 'cache-control', 'private, no-cache')
  setHeader(e, 'etag', tag)
  if (getHeader(e, 'if-none-match') === tag) {
    setResponseStatus(e, 304)
    return ''
  }
  setHeader(e, 'content-type', 'text/calendar; charset=utf-8')
  return ics
})
