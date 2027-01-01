import { recordActivity } from '../utils/store'
import {
  access,
  db,
  digest,
  fail,
  id,
  loginName,
  many,
  one,
  origin,
  token,
  write,
} from '../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { type Payload, type User } from '../utils/api'

export async function shareCalendar(user: User, payload: Payload) {
  return write(async (q) => {
    const cal = id.parse(payload.calendarId)
    await access(q, user.id, cal, 'owner')
    const who = await one<{ id: string }>(
      q,
      sql`select id from accounts where name=${loginName.parse(payload.name)} and id<>${user.id} and not disabled`,
    )
    if (!who) fail(404, 'User unavailable')
    if (payload.role === 'remove') {
      await q.execute(
        sql`delete from inbox where recipient=${who.id} and rev in (select rev from journal where cal=${cal})`,
      )
      await q.execute(
        sql`delete from members where cal=${cal} and who=${who.id}`,
      )
    } else {
      await q.execute(
        sql`insert into members values(${cal},${who.id},${z.enum(['viewer', 'editor']).parse(payload.role)}) on conflict(cal,who) do update set role=excluded.role`,
      )
    }
    return { ok: true }
  })
}

export async function publishFeed(user: User, payload: Payload) {
  const key = token(),
    cal = id.parse(payload.calendarId)
  await write(async (q) => {
    await access(q, user.id, cal, 'owner')
    await q.execute(
      sql`insert into feeds(key,cal) values(${digest(key)},${cal})`,
    )
    await recordActivity(q, user.id, 'feedAdded', 'WebCal')
  })
  return { url: origin() + '/ical/' + key + '.ics' }
}

export async function revokeAccess(user: User, payload: Payload) {
  const key = z.string().length(64).parse(payload.key)
  await write(async (q) => {
    const feed = await one(
      q,
      sql`delete from feeds where key=${key} and cal in (select id from calendars where owner=${user.id}) returning cal`,
    )
    const session = await one<{ kind: string }>(
      q,
      sql`delete from sessions where key=${key} and user_id=${user.id} returning kind`,
    )
    if (feed || session)
      await recordActivity(q, user.id, 'accessEnded', session?.kind ?? 'WebCal')
  })
  return { ok: true }
}

export async function listAccess(user: User) {
  return {
    activity: await many(
      db,
      sql`select action,kind,at from security_activity where user_id=${user.id} and at>=now()-interval '90 days' order by at desc,id desc limit 100`,
    ),
    current: await one(
      db,
      sql`select key,label,kind,created,seen,expires from sessions where key=${user.key} and user_id=${user.id}`,
    ),
    sessions: await many(
      db,
      sql`select key,label,kind,created,seen,expires from sessions where user_id=${user.id} and key<>${user.key} and expires>now() order by seen desc nulls last`,
    ),
    feeds: await many(
      db,
      sql`select f.* from feeds f join calendars c on c.id=f.cal where c.owner=${user.id}`,
    ),
    members: await many(
      db,
      sql`select a.name,m.role,m.cal from members m join accounts a on a.id=m.who join calendars c on c.id=m.cal where c.owner=${user.id}`,
    ),
  }
}
