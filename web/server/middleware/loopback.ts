// Canonicalize preview navigation before the browser establishes a session.
// Keep API writes, DAV requests and production hosts under their normal checks.
export default defineEventHandler((e) => {
  if (e.method !== 'GET' || !process.env.APP_URL) return
  const app = new URL(process.env.APP_URL)
  if (app.protocol !== 'http:' || app.hostname !== '127.0.0.1') return
  const alias = app.port ? 'localhost:' + app.port : 'localhost'
  if (getHeader(e, 'host') !== alias) return
  const { pathname, search } = getRequestURL(e)
  if (/^\/(calendar|agenda|settings|trash)?\/?$/.test(pathname))
    return sendRedirect(e, app.origin + pathname + search, 302)
})
