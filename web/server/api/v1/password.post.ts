import { limit } from '../../utils/http'
import { changePassword } from '../../services/credentials'
import { defineApiPost } from '../../utils/api'

export default defineApiPost(async (user, payload, event) => {
  limit(event)
  return changePassword(user, payload)
})
