import { defineApiPost } from '../../utils/api'
import { endSession } from '../../services/accounts'
export default defineApiPost(async (user, _payload, event) => {
  const result = await endSession(user)
  deleteCookie(event, 'kalendae', { path: '/' })
  return result
})
