import { defineApiGet } from '../../utils/api'
import { db } from '../../utils/store'
import { snapshot } from '../../utils/events'

export default defineApiGet(async (user) => {
  return (await snapshot(db, user.id)).filter((x) => !x.deleted)
})
