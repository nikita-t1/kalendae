import { defineApiPost } from '../../utils/api'
import { subscribe } from '../../utils/sources'

export default defineApiPost(async (user, payload) => {
  return subscribe(user.id, payload)
})
