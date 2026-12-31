import { defineApiGet } from '../../utils/api'
import { activeEvents } from '../../services/sync'
export default defineApiGet(activeEvents)
