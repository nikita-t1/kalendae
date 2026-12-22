import { id } from '../../utils/store'
import { defineApiPost } from '../../utils/api'
import { unsubscribe } from '../../utils/sources'

export default defineApiPost(async (user, payload) => {
  return unsubscribe(user.id, id.parse(payload.id))
})
