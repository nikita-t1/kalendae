import { isIPv4 } from 'node:net'

export function allowedOrigin(url: URL, allowLan: boolean) {
  if (url.protocol === 'https:') return true
  if (url.protocol !== 'http:') return false
  const host = url.hostname
  if (['localhost', '127.0.0.1'].includes(host)) return true
  return (
    allowLan &&
    isIPv4(host) &&
    /^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)/.test(host)
  )
}
