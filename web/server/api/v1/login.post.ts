import { limit } from '../../utils/http'
import { login } from '../../services/credentials'
import { issue } from '../../utils/session'
import { definePublicPost } from '../../utils/api'

export default definePublicPost(async (payload, event) => {
  limit(event)
  return issue(
    event,
    await login(payload),
    payload.mobile ? 'mobile' : 'web',
    payload.mobile ? 'Android' : 'Browser',
  )
})
