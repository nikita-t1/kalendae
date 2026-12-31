import { defineApiPost } from '../../utils/api'
import { createMember } from '../../services/accounts'
export default defineApiPost(createMember)
