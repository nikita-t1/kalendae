import { defineApiGet } from '../../utils/api'
import { calendars, db, many } from '../../utils/store'
import { snapshot } from '../../utils/events'
import { sql } from 'drizzle-orm'

export default defineApiGet(async (user) => {
  return db.transaction(
    async (q) => ({
      user: {
        id: user.id,
        name: user.name,
        admin: user.admin,
        displayName: user.display_name,
        avatarColor: user.avatar_color,
      },
      calendars: await calendars(q, user.id),
      events: await snapshot(q, user.id),
      inbox: await many(
        q,
        sql`select i.rev,j.cal,j.removed,j.at from inbox i join journal j on j.rev=i.rev
        join calendars c on c.id=j.cal left join members m on m.cal=c.id and m.who=i.recipient
        where i.recipient=${user.id} and (c.owner=${user.id} or m.who is not null) order by i.rev desc limit 50`,
      ),
    }),
    { isolationLevel: 'repeatable read', accessMode: 'read only' },
  )
})
