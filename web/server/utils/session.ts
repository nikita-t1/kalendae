import type { H3Event } from 'h3'
import { createSession, findSession, markSeen } from '../database/sessionKeys'
import { fail, origin } from './http'
export async function issue(
  e: H3Event,
  user: { id: string; name: string; admin: boolean; password?: string },
  kind: 'dav' | 'mobile' | 'web',
  label: string,
) {
  const key = await createSession(user, kind, label)
  if (!key) fail(401, 'Invalid login')
  if (kind === 'web')
    setCookie(e, 'kalendae', key, {
      httpOnly: true,
      secure: origin().startsWith('https:'),
      sameSite: 'lax',
      path: '/',
      maxAge: 2592000,
    })
  return {
    id: user.id,
    name: user.name,
    admin: user.admin,
    token: kind === 'web' ? undefined : key,
  }
}
export async function auth(e: H3Event, dav = false) {
  const h = getHeader(e, 'authorization') || ''
  const [name, pw] = Buffer.from(
    h.startsWith('Basic ') ? h.slice(6) : '',
    'base64',
  )
    .toString()
    .split(':')
  const bearer = h.startsWith('Bearer ')
  const key = dav ? pw : bearer ? h.slice(7) : getCookie(e, 'kalendae')
  const kind = dav ? 'dav' : bearer ? 'mobile' : 'web'

  const a = key && (await findSession(key, kind))
  if (!a || (dav && a.name !== name?.toLowerCase())) {
    if (dav)
      setHeader(
        e,
        'www-authenticate',
        'Basic realm="kalendae", charset="UTF-8"',
      )
    fail(401, 'Sign in required')
  }
  await markSeen(a.key)
  return a
}
