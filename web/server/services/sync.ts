import { digest } from '../utils/identifiers'
import { db, many, write, type DB } from '../database/connection'
import { calendars } from './permissions'
import type { Resource } from '../database/journal'
import { asEntry, mutate, snapshot } from './events'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { type Payload, type User } from '../utils/api'

export async function accountSnapshot(user: User) {
  return db.transaction(
    async (q) => ({
      ...(await metadata(q, user)),
      events: await snapshot(q, user.id),
    }),
    { isolationLevel: 'repeatable read', accessMode: 'read only' },
  )
}

export async function dismissChanges(user: User, payload: Payload) {
  await db.execute(
    sql`delete from inbox where recipient=${user.id} and rev<=${z
      .string()
      .regex(/^\d{1,18}$/)
      .parse(payload.rev)}`,
  )
  return { ok: true }
}

export async function activeEvents(user: User) {
  return (await snapshot(db, user.id)).filter((x) => !x.deleted)
}

export async function applyMutation(user: User, payload: Payload) {
  return write((q) => mutate(q, user.id, payload))
}

const cursorSchema = z.object({
  scope: z.string(),
  rev: z.string().regex(/^\d{1,19}$/),
})
export async function pull(user: User, body: Payload) {
  const limit = z.number().int().min(1).max(200).default(100).parse(body.limit)
  const cursor = cursorSchema.optional().parse(body.cursor)
  return db.transaction(
    async (q) => {
      const meta = await metadata(q, user)
      const ids = meta.calendars.map((c) => c.id).sort()
      const scope = digest(JSON.stringify([user.id, ids]))
      const high = meta.calendars.reduce(
        (n, c) => (BigInt(c.rev) > n ? BigInt(c.rev) : n),
        BigInt(0),
      )
      const reset =
        !cursor || cursor.scope !== scope || BigInt(cursor.rev) > high
      const after = reset ? '0' : cursor.rev
      const cutoff = new Date(Date.now() - 30 * 86400000).toISOString()
      const rows = await many<Resource>(
        q,
        sql`select * from resources where cal=any(${sql.param(ids)}::uuid[]) and rev>${after} and ics<>'' and (deleted is null or deleted>=${cutoff}) order by rev limit ${limit + 1}`,
      )
      return {
        ...meta,
        events: rows.slice(0, limit).map(asEntry),
        more: rows.length > limit,
        cursor: {
          scope,
          rev: rows.length > limit ? rows[limit - 1]!.rev : String(high),
        },
        reset,
        cutoff,
      }
    },
    { isolationLevel: 'repeatable read', accessMode: 'read only' },
  )
}

async function metadata(q: DB, user: User) {
  return {
    user: {
      id: user.id,
      name: user.name,
      admin: user.admin,
      displayName: user.display_name,
      preferences: user.preferences,
      avatarColor: user.avatar_color,
    },
    calendars: await calendars(q, user.id),

    inbox: await many<{ rev: string; cal: string; removed: boolean; at: Date }>(
      q,
      sql`select i.rev,j.cal,j.removed,j.at from inbox i join journal j on j.rev=i.rev
        join calendars c on c.id=j.cal left join members m on m.cal=c.id and m.who=i.recipient
        where i.recipient=${user.id} and (c.owner=${user.id} or m.who is not null) order by i.rev desc limit 50`,
    ),
  }
}
