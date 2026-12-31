import { defineApiPost } from '../../utils/api'
import { fail } from '../../utils/store'
import { splitCalendar } from '../../../shared/calendar'

export default defineApiPost(async (_user, body) => {
  if (typeof body.ics !== 'string') fail(400, 'Calendar required')
  try {
    return { events: splitCalendar(body.ics) }
  } catch {
    fail(400, 'Invalid or unsupported calendar')
  }
})
