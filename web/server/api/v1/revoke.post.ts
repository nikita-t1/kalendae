import { defineApiPost } from '../../utils/api'
import { revokeAccess } from '../../services/sharing'
export default defineApiPost(revokeAccess)
