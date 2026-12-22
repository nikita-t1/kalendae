import { definePublicGet } from '../../utils/api'
import { db, one } from '../../utils/store'
import { sql } from 'drizzle-orm'

export default definePublicGet(async () => {
  return { required: !(await one(db, sql`select 1 from accounts limit 1`)) }
})
