import { checkDatabase } from '../database/connection'
export default defineEventHandler(async () => {
  await checkDatabase()
  return { ready: true }
})
