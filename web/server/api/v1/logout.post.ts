import { defineApiPost } from '../../utils/api'
import { db } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default defineApiPost(async (user, _payload, event) => {
  await db.execute(sql`delete from sessions where key=${user.key}`)
  deleteCookie(event, 'kalendae', { path: '/' })
  return { ok: true }
})
