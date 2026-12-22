import { defineApiPost } from '../../utils/api'
import { access, db, digest, id, origin, token } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default defineApiPost(async (user, payload) => {
  const key = token(),
    cal = id.parse(payload.calendarId)
  await access(db, user.id, cal, 'owner')
  await db.execute(
    sql`insert into feeds(key,cal) values(${digest(key)},${cal})`,
  )
  return { url: origin() + '/ical/' + key + '.ics' }
})
