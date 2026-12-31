import { recordActivity } from '../utils/store'
import { accounts } from '../database/schema'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { db, fail, id, one, write } from '../utils/store'

export async function household(admin: boolean) {
  if (!admin) fail(403, 'Admin only')
  return {
    users: await db.query.accounts.findMany({
      columns: { id: true, name: true, admin: true, disabled: true },
      orderBy: accounts.name,
    }),
  }
}
export async function setDisabled(admin: boolean, input: unknown) {
  if (!admin) fail(403, 'Admin only')
  const data = z.object({ id, disabled: z.boolean() }).parse(input)
  return write(async (q) => {
    const user = await one(
      q,
      sql`update accounts set disabled=${data.disabled} where id=${data.id} and not admin returning id`,
    )
    if (!user) fail(404, 'Unknown household member')
    await recordActivity(
      q,
      data.id,
      data.disabled ? 'accountDisabled' : 'accountEnabled',
    )
    if (data.disabled)
      await q.execute(sql`delete from sessions where user_id=${data.id}`)
    return { ok: true }
  })
}
