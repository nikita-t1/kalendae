import { fail, origin } from '../utils/http'
import { digest, id, loginName, token } from '../utils/identifiers'
import { db, one, write } from '../database/connection'
import { access } from './permissions'
import { recordActivity } from '../database/maintenance'
import {
  accounts,
  calendars,
  feeds,
  members,
  securityActivity as activity,
  sessions,
} from '../database/schema'
import { and, desc, eq, gt, gte, ne, sql } from 'drizzle-orm'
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
    await q.insert(feeds).values({ key: digest(key), cal })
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
  const columns = {
    key: sessions.key,
    label: sessions.label,
    kind: sessions.kind,
    created: sessions.created,
    seen: sessions.seen,
    expires: sessions.expires,
  }
  const mine = eq(sessions.userId, user.id)
  const owned = eq(calendars.owner, user.id)
  const [current] = await db
    .select(columns)
    .from(sessions)
    .where(and(mine, eq(sessions.key, user.key)))
  return {
    current,
    activity: await db
      .select({ action: activity.action, kind: activity.kind, at: activity.at })
      .from(activity)
      .where(
        and(
          eq(activity.userId, user.id),
          gte(activity.at, sql`now()-interval '90 days'`),
        ),
      )
      .orderBy(desc(activity.at), desc(activity.id))
      .limit(100),
    sessions: await db
      .select(columns)
      .from(sessions)
      .where(
        and(mine, ne(sessions.key, user.key), gt(sessions.expires, sql`now()`)),
      )
      .orderBy(sql`${sessions.seen} desc nulls last`),
    feeds: await db
      .select({ key: feeds.key, cal: feeds.cal, created: feeds.created })
      .from(feeds)
      .innerJoin(calendars, eq(calendars.id, feeds.cal))
      .where(owned),
    members: await db
      .select({ name: accounts.name, role: members.role, cal: members.cal })
      .from(members)
      .innerJoin(accounts, eq(accounts.id, members.who))
      .innerJoin(calendars, eq(calendars.id, members.cal))
      .where(owned),
  }
}
