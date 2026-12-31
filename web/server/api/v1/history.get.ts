import { defineApiGet } from '../../utils/api'
import { readHistory } from '../../services/calendars'
export default defineApiGet((user, event) =>
  readHistory(user, getQuery(event).id),
)
