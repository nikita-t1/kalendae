import { defineApiGet } from '../../utils/api'
import { fail } from '../../utils/store'

// Keep unknown API URLs out of Nuxt's HTML application fallback.
export default defineApiGet(async () => fail(404, 'Unknown route'))
