import { defineApiGet } from '../../utils/api'
import { household } from '../../services/household'
export default defineApiGet((user) => household(user.admin))
