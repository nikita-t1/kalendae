import { defineApiPost } from '../../utils/api'
import { db } from '../../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'

export default defineApiPost(async (user, payload) => {
  const key = z.string().length(64).parse(payload.key)
  await db.execute(
    sql`delete from feeds where key=${key} and cal in (select id from calendars where owner=${user.id})`,
  )
  await db.execute(
    sql`delete from sessions where key=${key} and user_id=${user.id}`,
  )
  return { ok: true }
})
