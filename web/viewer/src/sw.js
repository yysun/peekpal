// The entire public demo is one document. Never intercept relay traffic,
// query strings, unrelated Pages projects or even other assets in our scope.
const home = self.registration.scope
const index = new URL('index.html', home).href
const cacheName = 'peekpal-demo:' + home
let pending

async function refresh() {
  const response = await fetch(home, { cache: 'no-cache', credentials: 'omit', redirect: 'error' })
  if (response.status !== 200 || !response.headers.get('Content-Type')?.startsWith('text/html'))
    throw Error('Demo unavailable')
  const text = await response.clone().text()
  if (!text.includes('<title>PeekPal — Plane demo</title>') || !text.trimEnd().endsWith('<!-- peekpal-demo -->'))
    throw Error('Incomplete demo')
  // A quota failure must not prevent online use.
  try {
    const cache = await caches.open(cacheName)
    await cache.put(home, response.clone())
  } catch {}
  return response
}

function sample() {
  // A foreground check and a launch can overlap. Give each its own body.
  pending ??= refresh().finally(() => { pending = undefined })
  return pending.then(response => response.clone())
}

self.addEventListener('install', event => event.waitUntil(sample()))
self.addEventListener('message', event => {
  if (event.data === 'refresh') event.waitUntil(sample().catch(() => {}))
})
self.addEventListener('fetch', event => {
  const { method, mode, url } = event.request
  if (method !== 'GET' || mode !== 'navigate' || (url !== home && url !== index)) return
  event.respondWith(sample().catch(async error => {
    const cached = await caches.match(home, { cacheName })
    if (cached) return cached
    throw error
  }))
})
