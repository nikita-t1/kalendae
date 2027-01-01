import { db, many } from '../database/connection'
import { calendars } from '../services/permissions'
import { body, fail } from '../utils/http'
import type { Resource } from '../database/journal'
import type { H3Event } from 'h3'
import { sql } from 'drizzle-orm'
import { DateTime } from 'luxon'
import { occurrences } from '../../shared/calendar'
import { asEntry, etag } from '../services/events'
import { absent, href, ns, parseXML, reports, response, xml } from './xml'

export const safeName = /^[a-zA-Z0-9._@+-]{1,250}\.ics$/

interface DavTarget {
  area?: string
  name?: string
  calendar?: {
    id: string
    rev: string
    name: string
    owner: string
    role: string
    color: string
  }
}

export async function properties(
  e: H3Event,
  user: { id: string; name: string },
  target: DavTarget,
) {
  const { area, name, calendar: c } = target
  const root = '/dav/'
  const principal = root + 'principals/' + user.id + '/'
  const home = root + 'calendars/' + user.id + '/'
  const base = home + c?.id + '/'
  const doc = parseXML(await body(e)),
    report =
      doc['calendar-query'] ??
      doc['calendar-multiget'] ??
      doc['sync-collection']
  if (String(e.method) === 'REPORT' && (!c || !report))
    fail(403, 'Unknown report')
  const want = Object.keys((report || doc.propfind)?.prop || {})
  const depth = getHeader(e, 'depth') === '1'
  const multi = (inner: string) => {
    setHeader(e, 'Content-Type', 'application/xml; charset=utf-8')
    setResponseStatus(e, 207)
    return (
      '<?xml version="1.0" encoding="utf-8"?><d:multistatus ' +
      ns +
      '>' +
      inner +
      '</d:multistatus>'
    )
  }
  const common = {
    'd:current-user-principal': href(principal),
    'c:calendar-home-set': href(home),
    'd:principal-URL': href(principal),
  }
  const collection = (x: NonNullable<DavTarget['calendar']>) =>
    response(
      home + x.id + '/',
      {
        ...common,
        'd:displayname': xml(x.name),
        'd:resourcetype': '<d:collection/><c:calendar/>',
        'd:owner': href(root + 'principals/' + x.owner + '/'),
        'a:calendar-color': x.color + 'FF',
        's:getctag': x.rev,
        'd:sync-token': 'urn:kalendae:' + x.id + ':' + x.rev,
        'd:supported-report-set': reports,
        'c:supported-calendar-component-set': '<c:comp name="VEVENT"/>',
        'd:current-user-privilege-set':
          '<d:privilege><d:read/></d:privilege>' +
          (x.role === 'viewer' ? '' : '<d:privilege><d:write/></d:privilege>'),
      },
      want,
    )
  if (!c) {
    const isPrincipal = area === 'principals'
    let data = response(
      isPrincipal ? principal : area ? home : root,
      {
        ...common,
        'd:displayname': xml(user.name),
        'd:resourcetype': isPrincipal ? '<d:principal/>' : '<d:collection/>',
      },
      want,
    )
    if (depth && area === 'calendars')
      data += (await calendars(db, user.id)).map(collection).join('')
    return multi(data)
  }
  let data = report || name ? '' : collection(c)
  if (!depth && !report && !name) return multi(data)
  const prefix = 'urn:kalendae:' + c.id + ':'
  const cursor = doc['sync-collection']?.['sync-token']
  if (
    cursor &&
    (!String(cursor).startsWith(prefix) ||
      !/^\d{1,18}$/.test(cursor.slice(prefix.length)) ||
      BigInt(cursor.slice(prefix.length)) > BigInt(c.rev))
  ) {
    setHeader(e, 'Content-Type', 'application/xml')
    setResponseStatus(e, 403)
    return '<d:error xmlns:d="DAV:"><d:valid-sync-token/></d:error>'
  }
  const since = cursor ? cursor.slice(prefix.length) : '0'
  const requested = new Set<string>()
  if (doc['calendar-multiget'])
    for (const x of [report.href].flat()) {
      if (
        typeof x !== 'string' ||
        !x.startsWith(base) ||
        !safeName.test(x.slice(base.length))
      )
        fail(400, 'Invalid href')
      requested.add(x.slice(base.length))
    }
  if (name) requested.add(name)
  const subset = requested.size > 0
  const range = report?.filter?.['comp-filter']?.['comp-filter']?.['time-range']
  const date = (v: string) => DateTime.fromISO(v, { zone: 'utc' })
  const rows = await many<Resource>(
    db,
    sql`select * from resources where cal=${c.id} and rev>${since} order by rev`,
  )
  for (const r of rows) {
    if (subset && !requested.has(r.href)) continue
    if (r.deleted) {
      if (cursor) data += absent(base + r.href)
      continue
    }
    if (
      range &&
      !occurrences(
        asEntry(r),
        date(range['@_start'] || '19000101'),
        date(range['@_end'] || '21000101'),
      ).length
    )
      continue
    requested.delete(r.href)
    data += response(
      base + r.href,
      {
        'd:getetag': xml(etag(r)),
        'd:getcontenttype': 'text/calendar; charset=utf-8',
        'd:resourcetype': '',
        ...(report ? { 'c:calendar-data': xml(r.ics) } : {}),
      },
      want,
    )
  }
  for (const file of requested) data += absent(base + file)
  if (doc['sync-collection'])
    data += '<d:sync-token>' + prefix + c.rev + '</d:sync-token>'
  return multi(data)
}
