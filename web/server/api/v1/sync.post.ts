import { defineApiPost } from '../../utils/api'
import { pull } from '../../services/sync'
export default defineApiPost(pull)
