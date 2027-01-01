import { register } from './credentials'
import { fail } from '../utils/http'
import { db, write } from '../database/connection'
import { recordActivity } from '../database/maintenance'
import { accounts, sessions } from '../database/schema'
import { eq } from 'drizzle-orm'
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
    await q
      .update(accounts)
      .set({ displayName: name, avatarColor: avatar })
      .where(eq(accounts.id, user.id))
    return { ok: true }
  })
}

export async function createMember(user: User, payload: Payload) {
  if (!user.admin) fail(403, 'Admin only')
  return write((q) => register(q, payload))
}

export async function setupStatus() {
  return {
    required: !(await db.select({ id: accounts.id }).from(accounts).limit(1))
      .length,
  }
}

export async function bootstrap(payload: Payload) {
  if (
    !process.env.SETUP_TOKEN ||
    process.env.SETUP_TOKEN.length < 20 ||
    payload.setupToken !== process.env.SETUP_TOKEN
  )
    fail(403, 'Invalid setup token')
  const u = await write(async (q) => {
    if ((await q.select({ id: accounts.id }).from(accounts).limit(1)).length)
      fail(409, 'Already initialized')
    return register(q, payload, true)
  })
  return u
}

export async function endSession(user: User) {
  await write(async (q) => {
    const [row] = await q
      .delete(sessions)
      .where(eq(sessions.key, user.key))
      .returning({ kind: sessions.kind })
    if (row) await recordActivity(q, user.id, 'signedOut', row.kind)
  })

  return { ok: true }
}
