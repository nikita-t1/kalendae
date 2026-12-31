import { recordActivity } from '../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import type { User, Payload } from '../utils/api'
import { fail, one, write } from '../utils/store'
const action = z.union([
  z.object({ others: z.literal(true) }).strict(),
  z
    .object({
      key: z.string().length(64),
      label: z.string().trim().min(1).max(80),
    })
    .strict(),
])
export function manageSession(user: User, body: Payload) {
  const input = action.parse(body)
  return write(async (q) => {
    if ('others' in input) {
      await q.execute(
        sql`delete from sessions where user_id=${user.id} and key<>${user.key} and kind in ('web','mobile')`,
      )
    } else {
      const changed = await one(
        q,
        sql`update sessions set label=${input.label} where key=${input.key} and user_id=${user.id} and expires>now() returning key`,
      )
      if (!changed) fail(404, 'Session not found')
    }
    await recordActivity(
      q,
      user.id,
      'others' in input ? 'othersEnded' : 'deviceNamed',
    )
    return { ok: true }
  })
}
