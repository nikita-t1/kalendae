import { fail } from '../../utils/http'
import { defineApiGet } from '../../utils/api'

// Keep unknown API URLs out of Nuxt's HTML application fallback.
export default defineApiGet(async () => fail(404, 'Unknown route'))
