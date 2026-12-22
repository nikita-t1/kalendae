import { defineApiPost } from '../../utils/api'
import { changePassword } from '../../utils/store'

export default defineApiPost(async (user, payload, event) => {
  return changePassword(event, user, payload)
})
