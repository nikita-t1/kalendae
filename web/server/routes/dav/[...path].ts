import { fail, safeError } from '../../utils/http'
import { auth } from '../../utils/session'
import { visibleCalendar } from '../../services/permissions'
import { properties, safeName } from '../../dav/properties'
import { readResource, writeResource } from '../../dav/resources'

export default defineEventHandler(async (e) => {
  try {
    setHeader(e, 'DAV', '1, calendar-access')
    setHeader(e, 'Allow', 'OPTIONS, GET, HEAD, PUT, DELETE, PROPFIND, REPORT')
    setHeader(e, 'Cache-Control', 'private, no-store')
    if (e.method === 'OPTIONS') {
      setResponseStatus(e, 204)
      return ''
    }
    const u = await auth(e, true)
    const parts = getRequestURL(e).pathname.split('/').filter(Boolean).slice(1)
    const [area, user, cal, name] = parts
    if (
      (area &&
        (user !== u.id || !['calendars', 'principals'].includes(area))) ||
      (area === 'principals' && cal) ||
      parts.length > 4 ||
      (name && !safeName.test(name))
    )
      fail(404, 'Unknown path')
    if (name && cal && ['PUT', 'DELETE'].includes(e.method))
      return await writeResource(e, u.id, cal, name)

    const calendar = cal ? await visibleCalendar(u.id, cal) : undefined
    if (name && cal && ['GET', 'HEAD'].includes(e.method))
      return await readResource(e, cal, name)

    if (!['PROPFIND', 'REPORT'].includes(String(e.method)))
      fail(405, 'Unsupported method')
    return await properties(e, u, { area, name, calendar })
  } catch (err) {
    return safeError(err)
  }
})
