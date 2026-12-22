import { defineApiPost } from '../../utils/api'
import { fail, register, write } from '../../utils/store'

export default defineApiPost(async (user, payload) => {
  if (!user.admin) fail(403, 'Admin only')
  return write((q) => register(q, payload))
})
