// The install step caches the shell and its versioned assets. No user responses are cached.
const cacheName = 'kalendae-shell-1'
self.addEventListener('install', (e) =>
  e.waitUntil(
    (async () => {
      const cache = await caches.open(cacheName)
      const shell = await fetch('/', { cache: 'reload' })
      const html = await shell.clone().text()
      const assets = [
        ...new Set(
          Array.from(
            html.matchAll(/(?:src|href)="(\/_nuxt\/[^"]+)"/g),
            (m) => m[1],
          ),
        ),
      ]
      await cache.addAll(['/icon.svg', '/app.webmanifest', ...assets])
      await cache.put('/', shell)
      await self.skipWaiting()
    })(),
  ),
)
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()))
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url)
  if (
    url.origin !== location.origin ||
    e.request.method !== 'GET' ||
    (!['/', '/icon.svg', '/app.webmanifest'].includes(url.pathname) &&
      !url.pathname.startsWith('/_nuxt/'))
  )
    return
  e.respondWith(
    (async () => {
      const cache = await caches.open(cacheName)
      try {
        const res = await fetch(e.request)
        if (res.ok) await cache.put(url.pathname, res.clone())
        return res
      } catch {
        return (await cache.match(url.pathname)) || Response.error()
      }
    })(),
  )
})
self.addEventListener('notificationclick', (e) => {
  e.notification.close()
  e.waitUntil(clients.openWindow('/'))
})
