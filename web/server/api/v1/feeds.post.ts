import { defineApiPost } from '../../utils/api'
import { publishFeed } from '../../services/sharing'
export default defineApiPost(publishFeed)
