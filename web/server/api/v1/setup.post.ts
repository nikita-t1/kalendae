import { definePublicPost } from '../../utils/api'
import { bootstrap } from '../../services/accounts'
import { limit, issue } from '../../utils/store'
export default definePublicPost(async (payload, event) => {
  limit(event)
  return issue(event, await bootstrap(payload), 'web', 'Browser')
})
