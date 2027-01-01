import { sql } from 'drizzle-orm'
import { db, many, type DB } from '../database/connection'
import { id } from '../utils/identifiers'
import { fail } from '../utils/http'
export function calendars(q: DB, user: string) {
  return many<{
    id: string
    owner: string
    name: string
    color: string
    rev: string
    role: string
    source: string | null
    checked: Date | null
    failed: boolean | null
  }>(
    q,
    sql`select c.*,s.checked,s.failed,s.config->>'type' as source,case when s.cal is not null then 'viewer' when c.owner=${user} then 'owner' else m.role end role from calendars c left join sources s on s.cal=c.id left join members m on m.cal=c.id and m.who=${user} where c.owner=${user} or m.who is not null order by c.name,c.id`,
  )
}
export async function access(
  q: DB,
  user: string,
  cal: string,
  required = 'viewer',
) {
  const c = (await calendars(q, user)).find((c) => c.id === id.parse(cal))
  if (!c) fail(404, 'Unknown calendar')
  if (
    (required === 'owner' && c.role !== 'owner') ||
    (required === 'editor' && c.role === 'viewer')
  )
    fail(403, 'Read only')
  return c
}

export function visibleCalendar(user: string, cal: string) {
  return access(db, user, cal)
}
