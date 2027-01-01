import zones from '../zones.json'
import { sql } from 'drizzle-orm'
import { z } from 'zod'
import {
  fields,
  splitSeries,
  editEvent,
  readEvent,
} from '../../shared/calendar'
import { access, fail, id, many, one, returning, type DB } from './store'

// Raw pg queries expose bigint revisions as decimal strings.
export type Resource = Omit<
  typeof import('../database/schema').resources.$inferSelect,
  'rev' | 'data' | 'deleted'
> & {
  rev: string
  deleted: string | null
  data: ReturnType<typeof readEvent>['data']
}
export const asEntry = (r: Resource) => ({
  ...r.data,
  id: r.id,
  uid: r.uid,
  rev: r.rev,
  calendarId: r.cal,
  ics: r.ics,
  deleted: r.deleted ?? undefined,
})
export const etag = (r: Pick<Resource, 'id' | 'rev'>) =>
  '"' + r.id + '-' + r.rev + '"'
function checked<T>(fn: () => T) {
  try {
    return fn()
  } catch {
    return fail(422, 'Invalid or unsupported event')
  }
}
export async function save(
  q: DB,
  actor: string,
  cal: string,
  resource: string,
  href: string,
  old: Resource | null | undefined,
  event: ReturnType<typeof readEvent> | null,
) {
  if (event?.data.zone && event.data.zone !== 'UTC') {
    const zone = event.data.zone
    const block = (zones as Record<string, string>)[zone]
    if (
      typeof block === 'string' &&
      !event.ics.includes('\r\nTZID:' + zone + '\r\n')
    ) {
      event = parseObject(
        event.ics.replace('BEGIN:VEVENT', () => block + '\r\nBEGIN:VEVENT'),
      )
    }
  }
  if (!old && !event) return fail(404, 'Unknown event')
  const { rev } = await returning<{ rev: string }>(
    q,
    sql`insert into journal(cal,resource,href,removed,actor) values(${cal},${resource},${href},${!event},${actor}) returning rev`,
  )
  await q.execute(sql`update calendars set rev=${rev} where id=${cal}`)
  await q.execute(sql`insert into inbox(recipient, rev) select who, ${rev} from
    (select owner as who from calendars where id=${cal} union select who from members where cal=${cal}) recipients
    where who<>${actor}`)
  if (old) {
    if (!old.deleted)
      await q.execute(
        sql`insert into history values(${old.rev},${old.id},${old.ics},now())`,
      )
    if (!event)
      return returning<Resource>(
        q,
        sql`update resources set rev=${rev},deleted=now() where id=${resource} returning *`,
      )
    if (old.uid !== event.uid) fail(409, 'UID mismatch')
    return returning<Resource>(
      q,
      sql`update resources set rev=${rev},deleted=null,ics=${event.ics},data=${JSON.stringify(event.data)} where id=${resource} returning *`,
    )
  }
  return returning<Resource>(
    q,
    sql`insert into resources(id,cal,href,uid,ics,data,rev) values(${resource},${cal},${href},${event!.uid},${event!.ics},${JSON.stringify(event!.data)},${rev}) returning *`,
  )
}
export const parseObject = (raw: string) => checked(() => readEvent(raw))
export async function mutate(q: DB, actor: string, b: Record<string, unknown>) {
  const cal = id.parse(b.calendarId),
    resource = id.parse(b.id),
    op = id.parse(b.opId)
  await access(q, actor, cal, 'editor')
  const prior = await one<{ resource: string }>(
    q,
    sql`select * from receipts where actor=${actor} and op=${op}`,
  )
  const old = await one<Resource>(
    q,
    sql`select * from resources where id=${resource} and cal=${cal}`,
  )
  if (prior) {
    if (prior.resource !== resource || !old) fail(409, 'Operation already used')
    return asEntry(old)
  }
  const kind = z.enum(['create', 'update', 'delete', 'restore']).parse(b.kind)
  if (kind === 'create' && old) fail(409, 'Event exists')
  if (kind !== 'create' && !old) fail(404, 'Unknown event')
  if (old?.deleted && kind !== 'restore') fail(410, 'Event deleted')
  if (old && !old.ics) fail(410, 'Event expired')
  let event = null
  if (kind === 'restore') {
    const row = b.version
      ? await one<{ ics: string }>(
          q,
          sql`select ics from history where resource=${resource} and rev=${String(b.version)}`,
        )
      : old
    if (!row) fail(404, 'Unknown version')
    event = parseObject(row.ics)
  } else if (kind !== 'delete') {
    if (b.ics && kind === 'create') event = parseObject(z.string().parse(b.ics))
    else {
      const patch = z.record(z.string(), z.unknown()).parse(b.changes)
      const data = fields.parse({ ...old?.data, ...patch })
      if (b.futureFrom !== undefined) {
        if (!old || kind !== 'update' || old.rev !== b.expectedRev)
          fail(409, 'Refresh before splitting')
        const date = z.string().date().parse(b.futureFrom)
        const split = checked(() =>
          splitSeries(old.ics, date, data, op + '@kalendae'),
        )
        await save(q, actor, cal, op, op + '.ics', null, split.future)
        event = split.past
      } else
        event = checked(() =>
          editEvent(old?.uid || resource + '@kalendae', data, old?.ics),
        )
    }
  }
  if (b.moveTo !== undefined) {
    const target = id.parse(b.moveTo)
    if (
      !old ||
      kind !== 'update' ||
      target === cal ||
      b.futureFrom !== undefined ||
      old.rev !== b.expectedRev
    )
      fail(409, 'Refresh before moving a series')
    await access(q, actor, target, 'editor')
    const priorTarget = await one<Resource>(
      q,
      sql`select * from resources where cal=${target} and uid=${old.uid}`,
    )
    if (priorTarget && !priorTarget.deleted) fail(409, 'UID already exists')
    await save(
      q,
      actor,
      target,
      priorTarget?.id ?? op,
      priorTarget?.href ?? op + '.ics',
      priorTarget,
      event,
    )
    event = null
  }
  const row = await save(
    q,
    actor,
    cal,
    resource,
    old?.href || resource + '.ics',
    old,
    event,
  )
  await q.execute(sql`insert into receipts values(${actor},${op},${resource})`)
  return asEntry(row)
}
export async function snapshot(q: DB, actor: string) {
  return (
    await many<Resource>(
      q,
      sql`select r.* from resources r join calendars c on c.id=r.cal left join members m on m.cal=r.cal and m.who=${actor} where (c.owner=${actor} or m.who is not null) and r.ics<>'' order by r.rev`,
    )
  ).map(asEntry)
}
