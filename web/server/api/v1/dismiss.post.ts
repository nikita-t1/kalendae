import { z } from 'zod'
import { defineApiPost } from '../../utils/api'
import { db } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default defineApiPost(async (user, payload) => {
  await db.execute(
    sql`delete from inbox where recipient=${user.id} and rev<=${z
      .string()
      .regex(/^\d{1,18}$/)
      .parse(payload.rev)}`,
  )
  return { ok: true }
})
