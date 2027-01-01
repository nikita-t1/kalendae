import { uuid } from '../utils/identifiers'
import { db, one, write } from '../database/connection'
import { body, fail } from '../utils/http'
import { access } from '../services/permissions'
import type { Resource } from '../database/journal'
import type { H3Event } from 'h3'
import { sql } from 'drizzle-orm'
import { etag, parseObject, save } from '../services/events'

export async function writeResource(
  e: H3Event,
  actor: string,
  cal: string,
  name: string,
) {
  const raw = e.method === 'PUT' ? await body(e) : null
  const result = await write(async (q) => {
    await access(q, actor, cal, 'editor')
    const old = await one<Resource>(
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
    const saved = await save(q, actor, cal, old?.id || uuid(), name, old, event)
    return { saved, created: !old }
  })
  setResponseStatus(e, result.created ? 201 : 204)
  if (raw === result.saved.ics) setHeader(e, 'ETag', etag(result.saved))
  return ''
}

export async function readResource(e: H3Event, cal: string, name: string) {
  const r = await one<Resource>(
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
