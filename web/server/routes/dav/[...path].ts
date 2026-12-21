import { XMLParser, XMLValidator } from 'fast-xml-parser'
import { sql } from 'drizzle-orm'
import { DateTime } from 'luxon'
import { occurrences } from '../../../shared/calendar'
import {
  auth,
  body,
  access,
  calendars,
  db,
  fail,
  many,
  one,
  safeError,
  uuid,
  write,
} from '../../utils/store'
import { asEntry, etag, parseObject, save } from '../../utils/events'

const xml = (value: any) =>
  String(value)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll('\r', '&#13;')
const href = (v: string) => '<d:href>' + xml(v) + '</d:href>'
const ns =
  'xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav" xmlns:a="http://apple.com/ns/ical/" xmlns:s="http://calendarserver.org/ns/"'
const reports = ['c:calendar-query', 'c:calendar-multiget', 'd:sync-collection']
  .map(
    (t) =>
      '<d:supported-report><d:report><' +
      t +
      '/></d:report></d:supported-report>',
  )
  .join('')
function response(path: string, props: Record<string, string>, want: string[]) {
  let good = '',
    missing = ''
  for (const tag of Object.keys(props)) {
    if (want.length && !want.includes(tag.split(':')[1]!)) continue
    good += '<' + tag + '>' + props[tag] + '</' + tag + '>'
  }
  for (const k of want)
    if (
      !Object.keys(props).some((t) => t.endsWith(':' + k)) &&
      /^[a-zA-Z][\w-]*$/.test(k)
    )
      missing += '<d:' + k + '/>'
  const part = (s: string, status: string) =>
    s
      ? '<d:propstat><d:prop>' +
        s +
        '</d:prop><d:status>HTTP/1.1 ' +
        status +
        '</d:status></d:propstat>'
      : ''
  return (
    '<d:response>' +
    href(path) +
    part(good, '200 OK') +
    part(missing, '404 Not Found') +
    '</d:response>'
  )
}
const absent = (path: string) =>
  '<d:response>' +
  href(path) +
  '<d:status>HTTP/1.1 404 Not Found</d:status></d:response>'
function parseXML(raw: string) {
  if (!raw) return {}
  if (/<!DOCTYPE|<!ENTITY/i.test(raw) || XMLValidator.validate(raw) !== true)
    return fail(400, 'Malformed XML')
  return new XMLParser({
    removeNSPrefix: true,
    ignoreAttributes: false,
    parseTagValue: false,
    maxNestedTags: 32,
    ignoreDeclaration: true,
  }).parse(raw)
}
const safeName = /^[a-zA-Z0-9._@+-]{1,250}\.ics$/
export default defineEventHandler(async (e) => {
  try {
    setHeader(e, 'DAV', '1, calendar-access')
    setHeader(e, 'Allow', 'OPTIONS, GET, HEAD, PUT, DELETE, PROPFIND, REPORT')
    setHeader(e, 'Cache-Control', 'private, no-store')
    if (e.method === 'OPTIONS') {
      setResponseStatus(e, 204)
      return ''
    }
    const u = await auth(e, true)
    const parts = getRequestURL(e).pathname.split('/').filter(Boolean).slice(1)
    const root = '/dav/',
      principal = root + 'principals/' + u.id + '/',
      home = root + 'calendars/' + u.id + '/'
    const [area, user, cal, name] = parts
    if (
      (area &&
        (user !== u.id || !['calendars', 'principals'].includes(area))) ||
      (area === 'principals' && cal) ||
      parts.length > 4 ||
      (name && !safeName.test(name))
    )
      fail(404, 'Unknown path')
    const base = home + cal + '/'
    if (name && cal && ['PUT', 'DELETE'].includes(e.method)) {
      const raw = e.method === 'PUT' ? await body(e) : null
      const result = await write(async (q) => {
        await access(q, u.id, cal, 'editor')
        const old = await one(
          q,
          sql`select * from resources where cal=${cal} and href=${name}`,
        )
        const match = getHeader(e, 'if-match'),
          none = getHeader(e, 'if-none-match')
        const exists = old && !old.deleted
        if (
          (match && (!exists || (match !== '*' && match !== etag(old)))) ||
          (none && exists && (none === '*' || none === etag(old)))
        )
          fail(412, 'Precondition failed')
        if (!exists && raw === null) fail(404, 'Missing event')
        if (old?.deleted) fail(409, 'Restore from trash first')
        const event = raw === null ? null : parseObject(raw)
        const saved = await save(
          q,
          u.id,
          cal,
          old?.id || uuid(),
          name,
          old,
          event,
        )
        return { saved, created: !old }
      })
      setResponseStatus(e, result.created ? 201 : 204)
      if (raw === result.saved.ics) setHeader(e, 'ETag', etag(result.saved))
      return ''
    }
    const c = cal ? await access(db, u.id, cal) : null
    if (name && ['GET', 'HEAD'].includes(e.method)) {
      const r = await one(
        db,
        sql`select * from resources where cal=${cal} and href=${name} and deleted is null`,
      )
      if (!r) fail(404, 'Unknown event')
      setHeader(e, 'ETag', etag(r))
      if (getHeader(e, 'if-none-match') === etag(r)) {
        setResponseStatus(e, 304)
        return ''
      }
      setHeader(e, 'Content-Type', 'text/calendar; charset=utf-8')
      return r.ics
    }
    if (!['PROPFIND', 'REPORT'].includes(String(e.method)))
      fail(405, 'Unsupported method')
    const doc = parseXML(await body(e)),
      report =
        doc['calendar-query'] ??
        doc['calendar-multiget'] ??
        doc['sync-collection']
    if (String(e.method) === 'REPORT' && (!cal || !report))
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
    const collection = (x: any) =>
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
            (x.role === 'viewer'
              ? ''
              : '<d:privilege><d:write/></d:privilege>'),
        },
        want,
      )
    if (!c) {
      const isPrincipal = area === 'principals'
      let data = response(
        isPrincipal ? principal : area ? home : root,
        {
          ...common,
          'd:displayname': xml(u.name),
          'd:resourcetype': isPrincipal ? '<d:principal/>' : '<d:collection/>',
        },
        want,
      )
      if (depth && area === 'calendars')
        data += (await calendars(db, u.id)).map(collection).join('')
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
    const range =
      report?.filter?.['comp-filter']?.['comp-filter']?.['time-range']
    const date = (v: string) => DateTime.fromISO(v, { zone: 'utc' })
    const rows = await many(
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
  } catch (err) {
    return safeError(err)
  }
})
