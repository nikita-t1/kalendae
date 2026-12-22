import { defineApiGet } from '../../utils/api'
import { access, db, id, many } from '../../utils/store'
import { combine } from '../../../shared/calendar'
import { sql } from 'drizzle-orm'

export default defineApiGet(async (user, event) => {
  const c = await access(db, user.id, id.parse(getQuery(event).id))
  setHeader(event, 'content-type', 'text/calendar; charset=utf-8')
  setHeader(
    event,
    'content-disposition',
    `attachment; filename="calendar.ics"; filename*=UTF-8''${encodeURIComponent(c.name.replace(/[/\\]/g, '_')).replace(/'/g, '%27')}.ics`,
  )
  return combine(
    await many(
      db,
      sql`select ics from resources where cal=${c.id} and deleted is null`,
    ),
  )
})
