import { id } from '../../utils/identifiers'
import { defineApiPost } from '../../utils/api'
import { unsubscribe } from '../../services/sources'

export default defineApiPost(async (user, payload) => {
  return unsubscribe(user.id, id.parse(payload.id))
})
