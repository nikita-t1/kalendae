import { defineApiPost } from '../../utils/api'
import { write } from '../../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'

export default defineApiPost(async (user, payload) => {
  const name = z
    .string()
    .trim()
    .max(64)
    // eslint-disable-next-line no-control-regex -- reject control characters in display names
    .regex(/^[^\x00-\x1f\x7f]*$/u)
    .parse(payload.displayName)
  const avatar = z
    .enum(['#3F51B5', '#008577', '#C2410C', '#BE185D', '#7E22CE'])
    .parse(payload.avatarColor)
  return write(async (q) => {
    await q.execute(
      sql`update accounts set display_name=${name}, avatar_color=${avatar} where id=${user.id}`,
    )
    return { ok: true }
  })
})
