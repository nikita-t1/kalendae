import { defineApiGet } from '../../utils/api'
import { db, many } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default defineApiGet(async (user) => {
  return {
    sessions: await many(
      db,
      sql`select key,label,kind,expires from sessions where user_id=${user.id} and key<>${user.key}`,
    ),
    feeds: await many(
      db,
      sql`select f.* from feeds f join calendars c on c.id=f.cal where c.owner=${user.id}`,
    ),
    members: await many(
      db,
      sql`select a.name,m.role,m.cal from members m join accounts a on a.id=m.who join calendars c on c.id=m.cal where c.owner=${user.id}`,
    ),
  }
})
