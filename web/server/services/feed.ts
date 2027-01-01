import { combine } from '../../shared/calendar'
import { feeds, resources } from '../database/schema'
import { db } from '../database/connection'
import { digest } from '../utils/identifiers'
import { fail } from '../utils/http'
import { and, eq, isNull } from 'drizzle-orm'
export async function readFeed(file: string) {
  if (!file.endsWith('.ics')) fail(404, 'Unknown feed')
  const [feed] = await db
    .select({ cal: feeds.cal })
    .from(feeds)
    .where(eq(feeds.key, digest(file.slice(0, -4))))
  if (!feed) fail(404, 'Unknown feed')
  const rows = await db
    .select({ ics: resources.ics })
    .from(resources)
    .where(and(eq(resources.cal, feed.cal), isNull(resources.deleted)))
    .orderBy(resources.id)
  const ics = combine(rows)
  return { ics, tag: '"' + digest(ics) + '"' }
}
