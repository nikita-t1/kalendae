import { id } from '../../utils/store'
import { defineApiPost } from '../../utils/api'
import { refreshSource } from '../../utils/sources'

export default defineApiPost(async (user, payload) => {
  return refreshSource(user.id, id.parse(payload.id))
})
