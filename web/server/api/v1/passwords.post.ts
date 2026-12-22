import { defineApiPost } from '../../utils/api'
import { issue } from '../../utils/store'
import { z } from 'zod'

export default defineApiPost(async (user, payload, event) => {
  return issue(
    event,
    user,
    'dav',
    z.string().trim().min(1).max(80).parse(payload.label),
  )
})
