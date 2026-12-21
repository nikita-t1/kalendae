export default defineEventHandler((e) => {
  const path = getRequestURL(e).pathname
  if (
    path === '/.well-known/caldav' ||
    (path === '/' && String(e.method) === 'PROPFIND')
  )
    return sendRedirect(e, '/dav/', 301)
})
