import { id } from '../utils/identifiers'
import { fail } from '../utils/http'
import { db, write } from '../database/connection'
import { recordActivity } from '../database/maintenance'
import { accounts, sessions } from '../database/schema'
import { and, eq } from 'drizzle-orm'
import { z } from 'zod'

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
    const [user] = await q
      .update(accounts)
      .set({ disabled: data.disabled })
      .where(and(eq(accounts.id, data.id), eq(accounts.admin, false)))
      .returning({ id: accounts.id })
    if (!user) fail(404, 'Unknown household member')
    await recordActivity(
      q,
      data.id,
      data.disabled ? 'accountDisabled' : 'accountEnabled',
    )
    if (data.disabled)
      await q.delete(sessions).where(eq(sessions.userId, data.id))
    return { ok: true }
  })
}
