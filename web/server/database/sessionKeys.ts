import { db, one, write } from './connection'
import { recordActivity } from './maintenance'
import { digest, token } from '../utils/identifiers'
import { sql } from 'drizzle-orm'

export async function createSession(
  user: { id: string; name: string; admin: boolean; password?: string },
  kind: 'dav' | 'mobile' | 'web',
  label: string,
) {
  const key = token()
  // A concurrent password reset must also invalidate an in-flight login.
  const created = await write(async (q) => {
    if (
      user.password &&
      !(await one(
        q,
        sql`select id from accounts where id=${user.id} and password=${user.password} and not disabled`,
      ))
    )
      return false
    await recordActivity(
      q,
      user.id,
      kind === 'dav' ? 'credentialAdded' : 'signedIn',
      kind,
    )
    await q.execute(
      sql`insert into sessions(key,user_id,kind,label,expires,created,seen) values(${digest(key)},${user.id},${kind},${label},now()+${kind === 'web' ? '30 days' : '365 days'}::interval,now(),now())`,
    )
    return true
  })
  return created ? key : undefined
}

export async function findSession(key: string, kind: string) {
  return await one<{
    id: string
    name: string
    admin: boolean
    display_name: string
    avatar_color: string
    preferences: Record<string, unknown> | null
    key: string
  }>(
    db,
    sql`select a.id,a.name,a.admin,a.display_name,a.avatar_color,a.preferences,s.key from sessions s join accounts a on a.id=s.user_id where s.key=${digest(key)} and s.kind=${kind} and s.expires>now() and not a.disabled`,
  )
}

export async function markSeen(key: string) {
  await db.execute(
    sql`update sessions set seen=now() where key=${key} and (seen is null or seen<now()-interval '5 minutes')`,
  )
}
