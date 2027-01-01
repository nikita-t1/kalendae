import type { Resource } from '../utils/events'
import { lookup } from 'node:dns/promises'
import { get } from 'node:https'
import ipaddr from 'ipaddr.js'
import Holidays from 'date-holidays'
import { DateTime } from 'luxon'
import { z } from 'zod'
import { sql } from 'drizzle-orm'
import { editEvent, fields, splitCalendar } from '../../shared/calendar'
import { db, digest, fail, id, many, one, uuid, write, type DB } from './store'
import { save } from './events'

const spec = z.discriminatedUnion('type', [
  z.object({
    type: z.literal('holidays'),
    country: z.string().regex(/^[A-Z]{2}$/),
    region: z.string().regex(/^[A-Z0-9-]{0,8}$/),
    lang: z.enum(['de', 'en']),
  }),
  z.object({ type: z.literal('ics'), url: z.string().max(2048) }),
])
type Source = z.infer<typeof spec>
type Item = ReturnType<typeof editEvent>

// Resolve once, refuse mixed public/private records, and connect only to that
// exact IP with the original name retained for certificate checks and SNI.
async function readRemote(input: string) {
  const url = new URL(input.replace(/^webcal:/i, 'https:'))
  if (
    url.protocol !== 'https:' ||
    url.port ||
    url.username ||
    url.password ||
    !url.hostname.includes('.') ||
    ipaddr.isValid(url.hostname)
  )
    throw Error('Use HTTPS')
  const replies = await lookup(url.hostname, { all: true, family: 4 })
  if (
    !replies.length ||
    replies.some((r) => ipaddr.process(r.address).range() !== 'unicast')
  )
    throw Error('Public addresses only')
  const ip = replies[0]!.address
  return new Promise<string>((resolve, reject) => {
    const req = get(
      {
        hostname: ip,
        servername: url.hostname,
        headers: { Host: url.hostname, Accept: 'text/calendar' },
        path: url.pathname + url.search,
        agent: false,
        signal: AbortSignal.timeout(10000),
      },
      (res) => {
        if (res.statusCode !== 200) {
          res.destroy()
          reject(Error('Feed unavailable'))
          return
        }
        let total = 0
        const chunks: Buffer[] = []
        res.on('data', (chunk) => {
          total += chunk.length
          if (total > 1500000) {
            res.destroy()
            reject(Error('Too large'))
            return
          }
          chunks.push(chunk)
        })
        res.on('error', reject)
        res.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')))
      },
    )
    req.on('error', reject)
  })
}
async function items(s: Source): Promise<Item[]> {
  if (s.type === 'ics') {
    const raw = await readRemote(s.url)
    // Never schedule alarms from a third-party calendar.
    const entries = splitCalendar(
      raw.replace(/^BEGIN:VALARM\r?\n[\s\S]*?^END:VALARM\r?\n/gim, ''),
    )
    if (!entries.length || entries.length > 1500)
      throw Error('Empty or oversized feed')
    return entries
  }
  const h = new Holidays()
  if (
    !Object.hasOwn(h.getCountries(), s.country) ||
    (s.region && !Object.hasOwn(h.getStates(s.country) || {}, s.region))
  )
    throw Error('Unknown holiday region')
  h.init(s.country, s.region || undefined, undefined, {
    languages: [s.lang],
    types: ['public'],
  })
  const y = new Date().getUTCFullYear()
  const rows = new Map<string, Item>()
  for (let yr = y - 1; yr <= y + 2; yr++)
    for (const d of h.getHolidays(yr)) {
      const start = d.date.slice(0, 10)
      const uid = [s.country, s.region, start, d.name].join('-')
      rows.set(
        uid,
        editEvent(
          digest(uid) + '@holidays',
          fields.parse({
            title: d.name,
            start,
            end: DateTime.fromISO(start).plus({ days: 1 }).toISODate(),
            zone: '',
          }),
        ),
      )
    }
  if (!rows.size) throw Error('No holidays')
  return [...rows.values()]
}
async function apply(q: DB, actor: string, cal: string, entries: Item[]) {
  const rows = await many<Resource>(
    q,
    sql`select * from resources where cal=${cal}`,
  )
  const existing = new Map(rows.map((r) => [r.uid, r]))
  for (const row of entries) {
    const old = existing.get(row.uid)
    existing.delete(row.uid)
    if (
      old &&
      !old.deleted &&
      old.ics.replace(/^DTSTAMP:.*$/gm, '') ===
        row.ics.replace(/^DTSTAMP:.*$/gm, '')
    )
      continue
    const key = old?.id || uuid()
    await save(q, actor, cal, key, key + '.ics', old, row)
  }
  for (const old of existing.values())
    if (!old.deleted) await save(q, actor, cal, old.id, old.href, old, null)
  await q.execute(
    sql`update sources set checked=now(),failed=false where cal=${cal}`,
  )
}
export async function subscribe(actor: string, input: Record<string, unknown>) {
  const source = spec.parse(input),
    name = z.string().trim().min(1).max(100).parse(input.name)
  const entries = await items(source).catch(() =>
    fail(422, 'Unable to read subscription or region'),
  )
  return write(async (q) => {
    const cal = uuid()
    await q.execute(
      sql`insert into calendars(id,owner,name,color) values(${cal},${actor},${name},'#9966CE')`,
    )
    await q.execute(
      sql`insert into sources(cal,config) values(${cal},${JSON.stringify(source)})`,
    )
    await apply(q, actor, cal, entries)
    return { id: cal, count: entries.length }
  })
}
export async function refreshSource(actor: string, cal: string) {
  const src = await one(
    db,
    sql`select config from sources join calendars on id=cal where cal=${id.parse(cal)} and owner=${actor}`,
  )
  if (!src) fail(404, 'Unknown source')
  try {
    const entries = await items(spec.parse(src.config))
    await write(async (q) => {
      if (await one(q, sql`select 1 from sources where cal=${cal}`))
        await apply(q, actor, cal, entries)
    })
    return { ok: true }
  } catch {
    await db.execute(
      sql`update sources set checked=now(),failed=true where cal=${cal}`,
    )
    return fail(422, 'Refresh failed. Previous data retained.')
  }
}
export async function refreshSources() {
  const rows = await many<{ owner: string; cal: string }>(
    db,
    sql`select owner,cal from sources join calendars on id=cal where checked<now()-interval '6 hours' order by checked limit 20`,
  )
  for (const row of rows)
    await refreshSource(row.owner, row.cal).catch(() => undefined)
}
export async function unsubscribe(actor: string, cal: string) {
  return write(async (q) => {
    if (
      !(await one(
        q,
        sql`select 1 from sources join calendars on id=cal where cal=${id.parse(cal)} and owner=${actor}`,
      ))
    )
      fail(404, 'Unknown source')
    await q.execute(
      sql`delete from history where resource in (select id from resources where cal=${cal})`,
    )
    await q.execute(sql`delete from sources where cal=${cal}`)
    await q.execute(sql`delete from resources where cal=${cal}`)
    await q.execute(sql`delete from journal where cal=${cal}`)
    await q.execute(sql`delete from calendars where id=${cal}`)
    return { ok: true }
  })
}
