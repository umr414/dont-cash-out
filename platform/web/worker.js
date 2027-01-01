// tools/web.ps1 replaces these two values after packing the complete game.
// Each deployment (including previews) owns only its exact list of files.
const revision = 'DCO_REVISION'
const files = /* DCO_ASSETS */ {}
const root = self.registration.scope
const prefix = 'dont-cash-out:' + root + '#'
const name = prefix + revision
const assets = new Map(Object.entries(files).map(([file, integrity]) => [new URL(file, root).href, integrity]))

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(name)
    try {
      // Atomic, integrity-checked population. A broken deployment or a
      // partial download leaves the previous playable build in service.
      await cache.addAll([...assets].map(([url, integrity]) =>
        new Request(url, {integrity, cache:'no-cache', credentials:'same-origin'})))
    } catch (error) {
      await caches.delete(name)
      throw error
    }
  })())
})

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys()
    await Promise.all(keys.filter(k => k.startsWith(prefix) && k !== name).map(k => caches.delete(k)))
    await self.clients.claim()
  })())
})

self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET' || event.request.headers.has('range')) return
  const uri = new URL(event.request.url)
  uri.hash = ''
  uri.search = ''
  const asset = uri.href === root ? new URL('index.html', root).href : uri.href
  if (!assets.has(asset)) return
  event.respondWith((async () => {
    const cache = await caches.open(name)
    const saved = await cache.match(asset)
    if (saved) return saved
    // Recover an evicted resource when back online. Never mix build versions.
    const response = await fetch(new Request(asset, {integrity:assets.get(asset)}))
    if (response.ok) await cache.put(asset, response.clone()).catch(() => {})
    return response
  })())
})

self.addEventListener('message', event => {
  if (event.data !== 'offline-check' || !event.ports[0]) return
  event.waitUntil((async () => {
    const cache = await caches.open(name)
    const found = new Set((await cache.keys()).map(r => r.url))
    event.ports[0].postMessage(assets.size > 0 && [...assets.keys()].every(url => found.has(url)))
  })())
})
