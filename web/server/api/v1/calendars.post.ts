import { defineApiPost } from '../../utils/api'
import { access, id, color, one, uuid, write } from '../../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'

export default defineApiPost(async (user, payload) => {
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
})
