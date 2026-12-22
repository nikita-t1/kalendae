import { defineApiPost } from '../../utils/api'
import { weather } from '../../utils/weather'

export default defineApiPost(async (_user, payload) => {
  return weather(payload)
})
