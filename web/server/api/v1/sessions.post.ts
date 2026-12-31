import { defineApiPost } from '../../utils/api'
import { manageSession } from '../../services/sessions'
export default defineApiPost(manageSession)
