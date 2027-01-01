import { issue } from '../../utils/session'
import { limit } from '../../utils/http'
import { definePublicPost } from '../../utils/api'
import { bootstrap } from '../../services/accounts'
export default definePublicPost(async (payload, event) => {
  limit(event)
  return issue(event, await bootstrap(payload), 'web', 'Browser')
})
