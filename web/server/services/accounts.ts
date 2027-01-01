import { recordActivity } from '../utils/store'
import { db, fail, one, register, write } from '../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { type Payload, type User } from '../utils/api'

export async function updateProfile(user: User, payload: Payload) {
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
}

export async function createMember(user: User, payload: Payload) {
  if (!user.admin) fail(403, 'Admin only')
  return write((q) => register(q, payload))
}

export async function setupStatus() {
  return { required: !(await one(db, sql`select 1 from accounts limit 1`)) }
}

export async function bootstrap(payload: Payload) {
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
  return u
}

export async function endSession(user: User) {
  await write(async (q) => {
    const row = await one<{ kind: string }>(
      q,
      sql`delete from sessions where key=${user.key} returning kind`,
    )
    if (row) await recordActivity(q, user.id, 'signedOut', row.kind)
  })

  return { ok: true }
}
