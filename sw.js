// tools/web.ps1 replaces these two values after packing the complete game.
// Each deployment (including previews) owns only its exact list of files.
const revision = '6261F1AADA059C5930261698'
const files = {"index.html":"sha256-5N9KHU0aAlBPXKAqgH+qaSny7cdHoEMskA2NiH/XWwY=","index.js":"sha256-xDDQ6Pv9u3VrGAnve1u1oxMTJe0QC9I8j/nzUxKbvRY=","index.wasm":"sha256-/5pt0ShiVoDlYUTGgUQ5fDroEY97SvI63oXlre5ERuA=","index.pck":"sha256-PRUz6hKg63CBKBL+NiFCx9qOuTaFRDcnHX1mID4J3EI=","index.png":"sha256-PLRJXAuY375LZjy/K2g2RzVyM5vrZtkCNniTFipwvg4=","index.icon.png":"sha256-F1hzJNicihUWBu5a1F+woLxWyrg2eTS0ztPXfgE+jeA=","index.apple-touch-icon.png":"sha256-Y3f5RVlze9KCoTwyTknFIZ9ATAPr5sLtb6QOEx1ahvQ=","index.audio.position.worklet.js":"sha256-lWOnHM8B5Aiyyjf1oMmUWknwPCSXHDx7iLwMjwR6dKk=","index.audio.worklet.js":"sha256-W0dqnJzmQsDuQlZDbRvDHZw4+GisoPmo4qV8GNLewqM=","wordmark.png":"sha256-aYK6wEuJlxCyEgiXFu4YqEBLMBTbmdOC0cr54FxgTUA=","manifest.webmanifest":"sha256-PdVFip0IDcp7EQ3xJbb+ghNUeJ2NzxMFVzjqh+ODYPw=","app-192.png":"sha256-Y3f5RVlze9KCoTwyTknFIZ9ATAPr5sLtb6QOEx1ahvQ=","app-512.png":"sha256-oiZlng5uBBX9llG83/Scg/oq7eLnbq7jMCpw4G2bsRw=","LilitaOne-Regular.ttf":"sha256-9bZBxFxp13LuTtpoe8n9pBHVytawtFNxSR2kWAy8jVk=","Barlow-SemiBold.ttf":"sha256-hld8sy+KvjZz21PKD0Ih5oVnUaT2cwyGfgD3IPi7H8U="}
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
