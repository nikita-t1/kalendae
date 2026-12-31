import { defineApiGet } from '../../utils/api'
import { exportCalendar } from '../../services/calendars'
export default defineApiGet(async (user, event) => {
  const c = await exportCalendar(user, getQuery(event).id)
  setHeader(event, 'content-type', 'text/calendar; charset=utf-8')
  setHeader(
    event,
    'content-disposition',
    `attachment; filename="calendar.ics"; filename*=UTF-8''${encodeURIComponent(c.name.replace(/[/\\]/g, '_')).replace(/'/g, '%27')}.ics`,
  )
  return c.ics
})
