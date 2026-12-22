import { definePublicPost } from '../../utils/api'
import { fail, issue, limit, one, register, write } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default definePublicPost(async (payload, event) => {
  limit(event)
  if (
    !process.env.SETUP_TOKEN ||
    process.env.SETUP_TOKEN.length < 20 ||
    payload.setupToken !== process.env.SETUP_TOKEN
  )
    fail(403, 'Invalid setup token')
  const u = await write(async (q) => {
    if (await one(q, sql`select 1 from accounts limit 1`))
      fail(409, 'Already initialized')
    return register(q, payload, true)
  })
  return issue(event, u, 'web', 'Browser')
})
