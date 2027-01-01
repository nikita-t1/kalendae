import { id } from '../../utils/identifiers'
import { defineApiPost } from '../../utils/api'
import { refreshSource } from '../../services/sources'

export default defineApiPost(async (user, payload) => {
  return refreshSource(user.id, id.parse(payload.id))
})
