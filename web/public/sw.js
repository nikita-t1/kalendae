// The install step caches the shell and its versioned assets. No user responses are cached.
const cacheName = 'kalendae-shell-10';
const publicAssets = [
  '/app.webmanifest',
  '/icon.svg',
  '/icon-192.png',
  '/icon-512.png',
  '/icon-maskable.png',
  '/apple-touch-icon.png',
];
const pages = new Set(['/', '/calendar', '/agenda', '/trash', '/settings']);
self.addEventListener('install', (e) =>
  e.waitUntil(
    (async () => {
      const cache = await caches.open(cacheName);
      const shell = await fetch('/', { cache: 'reload' });
      const html = await shell.clone().text();
      const assets = [
        ...new Set(
          Array.from(
            html.matchAll(/(?:src|href)="(\/_nuxt\/[^"]+)"/g),
            (m) => m[1],
          ),
        ),
      ];
      await cache.addAll([
        ...publicAssets.map((path) => new Request(path, { cache: 'reload' })),
        ...assets,
      ]);
      await cache.put('/', shell);
      await self.skipWaiting();
    })(),
  ),
);
self.addEventListener('activate', (e) =>
  e.waitUntil(
    (async () => {
      await Promise.all(
        ['kalendae-shell-1', 'kalendae-shell-2', 'kalendae-shell-3', 'kalendae-shell-4', 'kalendae-shell-5', 'kalendae-shell-6', 'kalendae-shell-7', 'kalendae-shell-8'].map((key) =>
          caches.delete(key),
        ),
      );
      await self.clients.claim();
    })(),
  ),
);
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  const shell =
    e.request.mode === 'navigate' &&
    pages.has(url.pathname.replace(/\/$/, '') || '/');
  const key = shell ? '/' : url.pathname;
  if (
    url.origin !== location.origin ||
    e.request.method !== 'GET' ||
    (!shell &&
      !publicAssets.includes(url.pathname) &&
      !url.pathname.startsWith('/_nuxt/'))
  )
    return;
  e.respondWith(
    (async () => {
      const cache = await caches.open(cacheName);
      try {
        const res = await fetch(e.request);
        if (res.ok) await cache.put(key, res.clone());
        return res;
      } catch {
        return (await cache.match(key)) || Response.error();
      }
    })(),
  );
});
self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  e.waitUntil(clients.openWindow('/'));
});
