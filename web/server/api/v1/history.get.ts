import { defineApiGet } from '../../utils/api'
import { access, db, fail, id, many, one } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default defineApiGet(async (user, event) => {
  const r = await one(
    db,
    sql`select * from resources where id=${id.parse(getQuery(event).id)}`,
  )
  if (!r) fail(404, 'Unknown event')
  await access(db, user.id, r.cal, 'editor')
  return many(
    db,
    sql`select rev,at,ics from history where resource=${r.id} order by rev desc`,
  )
})
