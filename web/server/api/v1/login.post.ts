import { definePublicPost } from '../../utils/api'
import { issue, login } from '../../utils/store'

export default definePublicPost(async (payload, event) => {
  return issue(
    event,
    await login(event, payload),
    payload.mobile ? 'mobile' : 'web',
    payload.mobile ? 'Android' : 'Browser',
  )
})
