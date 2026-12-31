import { calendars, db, many, write } from '../utils/store'
import { mutate, snapshot } from '../utils/events'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { type Payload, type User } from '../utils/api'

export async function accountSnapshot(user: User) {
  return db.transaction(
    async (q) => ({
      user: {
        id: user.id,
        name: user.name,
        admin: user.admin,
        displayName: user.display_name,
        avatarColor: user.avatar_color,
      },
      calendars: await calendars(q, user.id),
      events: await snapshot(q, user.id),
      inbox: await many(
        q,
        sql`select i.rev,j.cal,j.removed,j.at from inbox i join journal j on j.rev=i.rev
        join calendars c on c.id=j.cal left join members m on m.cal=c.id and m.who=i.recipient
        where i.recipient=${user.id} and (c.owner=${user.id} or m.who is not null) order by i.rev desc limit 50`,
      ),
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
