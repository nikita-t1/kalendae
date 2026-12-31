import { definePublicGet } from '../../utils/api'
import { setupStatus } from '../../services/accounts'
export default definePublicGet(setupStatus)
