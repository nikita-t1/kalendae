import { defineApiPost } from '../../utils/api'
import { write } from '../../utils/store'
import { mutate } from '../../utils/events'

export default defineApiPost(async (user, payload) => {
  return write((q) => mutate(q, user.id, payload))
})
