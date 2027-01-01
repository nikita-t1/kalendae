import { readFeed } from '../../services/feed'
export default defineEventHandler(async (e) => {
  const { ics, tag } = await readFeed(getRouterParam(e, 'file') || '')
  setHeader(e, 'cache-control', 'private, no-cache')
  setHeader(e, 'etag', tag)
  if (getHeader(e, 'if-none-match') === tag) {
    setResponseStatus(e, 304)
    return ''
  }
  setHeader(e, 'content-type', 'text/calendar; charset=utf-8')
  return ics
})
