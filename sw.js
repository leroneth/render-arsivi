// Render Arşivi service worker: app shell network-first, render images cache-first (keyed without the signed token)
const SHELL = 'ra-shell-v5', IMG = 'ra-img-v1';
const FILES = ['./', './index.html', './config.js', './manifest.webmanifest', './icon-180.png', './icon-192.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(SHELL).then(c => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== SHELL && k !== IMG).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  const req = e.request; if (req.method !== 'GET') return;
  const u = new URL(req.url);
  if (u.pathname.includes('/storage/v1/object/sign/renders/')) {
    const key = u.origin + u.pathname;
    e.respondWith(caches.open(IMG).then(async c => {
      const hit = await c.match(key); if (hit) return hit;
      const res = await fetch(req);
      if (res.ok || res.type === 'opaque') c.put(key, res.clone()).catch(() => {});
      return res;
    }));
    return;
  }
  if (u.origin === location.origin) {
    e.respondWith(fetch(req).then(res => { if (res.ok) { const cl = res.clone(); caches.open(SHELL).then(c => c.put(req, cl)); } return res; })
      .catch(() => caches.match(req).then(r => r || caches.match('./index.html'))));
  }
});
