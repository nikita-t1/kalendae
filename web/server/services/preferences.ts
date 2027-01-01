import { db } from '../database/connection'
import { accounts } from '../database/schema'
import { eq } from 'drizzle-orm'
import { z } from 'zod'
import type { User, Payload } from '../utils/api'
const defaults = z
  .object({
    hour: z.number().int().min(0).max(23),
    minutes: z
      .number()
      .refine((n) => [15, 30, 45, 60, 90, 120, 180].includes(n)),
    reminders: z.array(z.number().int().min(0).max(525600)).max(8),
    sunday: z.boolean(),
    ampm: z.boolean(),
    weekNumbers: z.boolean(),
  })
  .strict()
export async function savePreferences(user: User, body: Payload) {
  const value = defaults.parse(body)
  await db
    .update(accounts)
    .set({ preferences: value })
    .where(eq(accounts.id, user.id))
  return { ok: true }
}
