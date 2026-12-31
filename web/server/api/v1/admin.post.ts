import { defineApiPost } from '../../utils/api'
import { setDisabled } from '../../services/household'
export default defineApiPost((user, body) => setDisabled(user.admin, body))
