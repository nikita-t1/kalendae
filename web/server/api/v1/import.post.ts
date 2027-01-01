import { defineApiPost } from '../../utils/api'
import { previewImport } from '../../services/calendars'
export default defineApiPost((_user, payload) => previewImport(payload))
