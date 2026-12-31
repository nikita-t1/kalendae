import { defineApiGet } from '../../utils/api'
import { accountSnapshot } from '../../services/sync'
export default defineApiGet(accountSnapshot)
