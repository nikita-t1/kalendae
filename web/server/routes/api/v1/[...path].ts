import { weather } from '../../../utils/weather'
import { subscribe, refreshSource, unsubscribe } from '../../../utils/sources'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import { combine } from '../../../../shared/calendar'
import {
  auth,
  body,
  access,
  calendars,
  changePassword,
  color,
  db,
  digest,
  fail,
  id,
  issue,
  limit,
  login,
  loginName,
  many,
  one,
  origin,
  register,
  safeError,
  token,
  uuid,
  write,
} from '../../../utils/store'
import { asEntry, mutate, snapshot } from '../../../utils/events'
export default defineEventHandler(async (e) => {
  setHeader(e, 'cache-control', 'no-store')
  try {
    const path = getRequestURL(e).pathname.slice('/api/v1/'.length)
    const route = e.method + ' ' + path
    if (e.method !== 'GET') {
      if (
        e.method !== 'POST' ||
        !getHeader(e, 'content-type')?.startsWith('application/json')
      )
        fail(415, 'JSON required')
      if (
        getHeader(e, 'origin') !== origin() &&
        getHeader(e, 'x-kalendae') !== 'android'
      )
        fail(403, 'Origin mismatch')
      if (getHeader(e, 'origin') && getHeader(e, 'origin') !== origin())
        fail(403, 'Origin mismatch')
    }
    const b =
      e.method === 'POST'
        ? z.record(z.string(), z.any()).parse(JSON.parse(await body(e)))
        : {}
    if (route === 'GET setup')
      return { required: !(await one(db, sql`select 1 from accounts limit 1`)) }
    if (route === 'POST setup') {
      limit(e)
      if (
        !process.env.SETUP_TOKEN ||
        process.env.SETUP_TOKEN.length < 20 ||
        b.setupToken !== process.env.SETUP_TOKEN
      )
        fail(403, 'Invalid setup token')
      const u = await write(async (q) => {
        if (await one(q, sql`select 1 from accounts limit 1`))
          fail(409, 'Already initialized')
        return register(q, b, true)
      })
      return issue(e, u, 'web', 'Browser')
    }
    if (route === 'POST login')
      return issue(
        e,
        await login(e, b),
        b.mobile ? 'mobile' : 'web',
        b.mobile ? 'Android' : 'Browser',
      )
    const u = await auth(e)
    switch (route) {
      case 'POST weather':
        return await weather(b)
      case 'GET state':
        return db.transaction(
          async (q) => ({
            user: {
              id: u.id, name: u.name, admin: u.admin,
              displayName: u.display_name, avatarColor: u.avatar_color,
            },
            calendars: await calendars(q, u.id),
            events: await snapshot(q, u.id),
            inbox: await many(
              q,
              sql`select i.rev,j.cal,j.removed,j.at from inbox i join journal j on j.rev=i.rev
              join calendars c on c.id=j.cal left join members m on m.cal=c.id and m.who=i.recipient
              where i.recipient=${u.id} and (c.owner=${u.id} or m.who is not null) order by i.rev desc limit 50`,
            ),
          }),
          { isolationLevel: 'repeatable read', accessMode: 'read only' },
        )
      case 'POST dismiss':
        await db.execute(
          sql`delete from inbox where recipient=${u.id} and rev<=${z
            .string()
            .regex(/^\d{1,18}$/)
            .parse(b.rev)}`,
        )
        return { ok: true }
      case 'GET events':
        return (await snapshot(db, u.id)).filter((x) => !x.deleted)
      case 'POST events':
        return await write((q) => mutate(q, u.id, b))
      case 'GET history': {
        const r = await one(
          db,
          sql`select * from resources where id=${id.parse(getQuery(e).id)}`,
        )
        if (!r) fail(404, 'Unknown event')
        await access(db, u.id, r.cal, 'editor')
        return await many(
          db,
          sql`select rev,at,ics from history where resource=${r.id} order by rev desc`,
        )
      }
      case 'POST logout':
        await db.execute(sql`delete from sessions where key=${u.key}`)
        deleteCookie(e, 'kalendae', { path: '/' })
        return { ok: true }
      case 'POST users':
        if (!u.admin) fail(403, 'Admin only')
        return await write((q) => register(q, b))
      case 'POST subscribe':
        return await subscribe(u.id, b)
      case 'POST refresh':
        return await refreshSource(u.id, b.id)
      case 'POST unsubscribe':
        return await unsubscribe(u.id, b.id)
      case 'POST calendars':
        return await write(async (q) => {
          const name = z.string().trim().min(1).max(100).parse(b.name),
            hex = color.parse(b.color)
          if (b.id) {
            await access(q, u.id, b.id, 'owner')
            return one(
              q,
              sql`update calendars set name=${name},color=${hex} where id=${b.id} returning *`,
            )
          }
          return one(
            q,
            sql`insert into calendars(id,owner,name,color) values(${uuid()},${u.id},${name},${hex}) returning *`,
          )
        })
      case 'POST share':
        return await write(async (q) => {
          const cal = id.parse(b.calendarId)
          await access(q, u.id, cal, 'owner')
          const who = await one(
            q,
            sql`select id from accounts where name=${loginName.parse(b.name)} and id<>${u.id} and not disabled`,
          )
          if (!who) fail(404, 'User unavailable')
          if (b.role === 'remove')
            await q.execute(
              sql`delete from inbox where recipient=${who.id} and rev in (select rev from journal where cal=${cal})`,
            )
          if (b.role === 'remove')
            await q.execute(
              sql`delete from members where cal=${cal} and who=${who.id}`,
            )
          else
            await q.execute(
              sql`insert into members values(${cal},${who.id},${z.enum(['viewer', 'editor']).parse(b.role)}) on conflict(cal,who) do update set role=excluded.role`,
            )
          return { ok: true }
        })
      case 'POST feeds': {
        const key = token(),
          cal = id.parse(b.calendarId)
        await access(db, u.id, cal, 'owner')
        await db.execute(
          sql`insert into feeds(key,cal) values(${digest(key)},${cal})`,
        )
        return { url: origin() + '/ical/' + key + '.ics' }
      }
      case 'GET access':
        return {
          sessions: await many(
            db,
            sql`select key,label,kind,expires from sessions where user_id=${u.id} and key<>${u.key}`,
          ),
          feeds: await many(
            db,
            sql`select f.* from feeds f join calendars c on c.id=f.cal where c.owner=${u.id}`,
          ),
          members: await many(
            db,
            sql`select a.name,m.role,m.cal from members m join accounts a on a.id=m.who join calendars c on c.id=m.cal where c.owner=${u.id}`,
          ),
        }
      case 'POST revoke': {
        const key = z.string().length(64).parse(b.key)
        await db.execute(
          sql`delete from feeds where key=${key} and cal in (select id from calendars where owner=${u.id})`,
        )
        await db.execute(
          sql`delete from sessions where key=${key} and user_id=${u.id}`,
        )
        return { ok: true }
      }
      case 'POST profile': {
        const name = z.string().trim().max(64).regex(/^[^\x00-\x1f\x7f]*$/u).parse(b.displayName)
        const avatar = z.enum(['#3F51B5', '#008577', '#C2410C', '#BE185D', '#7E22CE']).parse(b.avatarColor)
        return await write(async (q) => {
          await q.execute(sql`update accounts set display_name=${name}, avatar_color=${avatar} where id=${u.id}`)
          return { ok: true }
        })
      }
      case 'POST password':
        return await changePassword(e, u, b)
      case 'POST passwords':
        return issue(
          e,
          u,
          'dav',
          z.string().trim().min(1).max(80).parse(b.label),
        )
      case 'GET export': {
        const c = await access(db, u.id, id.parse(getQuery(e).id))
        setHeader(e, 'content-type', 'text/calendar; charset=utf-8')
        setHeader(
          e,
          'content-disposition',
          `attachment; filename="calendar.ics"; filename*=UTF-8''${encodeURIComponent(c.name.replace(/[/\\]/g, '_')).replace(/'/g, '%27')}.ics`,
        )
        return combine(
          await many(
            db,
            sql`select ics from resources where cal=${c.id} and deleted is null`,
          ),
        )
      }
    }
    return fail(404, 'Unknown route')
  } catch (err) {
    return safeError(err)
  }
})
