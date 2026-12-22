import { defineApiPost } from '../../utils/api'
import { access, fail, id, loginName, one, write } from '../../utils/store'
import { sql } from 'drizzle-orm'
import { z } from 'zod'

export default defineApiPost(async (user, payload) => {
  return write(async (q) => {
    const cal = id.parse(payload.calendarId)
    await access(q, user.id, cal, 'owner')
    const who = await one(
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
})
