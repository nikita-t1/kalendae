import { hash, verify } from '@node-rs/argon2'
import { z } from 'zod'
import { sql } from 'drizzle-orm'
import { db, one, write, type DB } from '../database/connection'
import { recordActivity } from '../database/maintenance'
import * as schema from '../database/schema'
import { loginName, uuid } from '../utils/identifiers'
import { fail } from '../utils/http'
const accountPassword = z.string().min(12).max(256)
function hashPassword(password: string) {
  return hash(password, { memoryCost: 19456, timeCost: 2, parallelism: 1 })
}
export async function changePassword(
  user: { id: string; key: string },
  b: Record<string, unknown>,
) {
  const current = z.string().max(256).parse(b.currentPassword)
  const next = accountPassword.parse(b.newPassword)
  const row = await one<{ password: string }>(
    db,
    sql`select password from accounts where id=${user.id} and not disabled`,
  )
  if (!row || !(await verify(row.password, current)))
    fail(403, 'Incorrect current password')
  const replacement = await hashPassword(next)
  return write(async (q) => {
    const changed = await one(
      q,
      sql`update accounts set password=${replacement}
      where id=${user.id} and password=${row.password} and not disabled
      and exists (select 1 from sessions where key=${user.key} and user_id=${user.id} and expires>now())
      returning id`,
    )
    if (!changed) fail(409, 'Sign in again')
    await recordActivity(q, user.id, 'passwordUpdated')
    await q.execute(
      sql`delete from sessions where user_id=${user.id} and key<>${user.key} and kind in ('web','mobile')`,
    )
    return { ok: true }
  })
}
export async function register(
  q: DB,
  b: Record<string, unknown>,
  admin = false,
) {
  const name = loginName.parse(b.name)
  const uid = uuid(),
    pass = await hashPassword(accountPassword.parse(b.password))
  await q
    .insert(schema.accounts)
    .values({ id: uid, name, password: pass, admin })
  await q
    .insert(schema.calendars)
    .values({ id: uuid(), owner: uid, name: 'Personal', color: '#4398EE' })
  return { id: uid, name, admin }
}
export async function login(b: Record<string, unknown>) {
  const name = loginName.parse(b.name)
  const a = await one<{
    id: string
    name: string
    admin: boolean
    password: string
  }>(db, sql`select * from accounts where name=${name} and not disabled`)
  const password = z.string().max(256).parse(b.password)
  if (!a || !(await verify(a.password, password))) {
    if (a)
      await recordActivity(db, a.id, 'loginFailed', b.mobile ? 'mobile' : 'web')
    fail(401, 'Invalid login')
  }
  return a
}
