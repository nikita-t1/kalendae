import { defineApiPost } from '../../utils/api'
import { saveCalendar } from '../../services/calendars'
export default defineApiPost(saveCalendar)
