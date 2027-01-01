// A short-lived, host-led WebSocket room. A Durable Object owns one invite.
// No database writes, accounts, analytics, game state or message logging.
const pattern = /^\/v4\/([A-HJ-NP-Z2-9]{7})\/([1-9]\d{0,9})$/
const MAX_ID = 0x3fffffff
const HOST = 1
const MAX_SEATS = 4
const encoder = new TextEncoder()
const simple = (text, status) => new Response(text, {status,headers:{'cache-control':'no-store'}})

export default {
  async fetch(request, env) {
    const url = new URL(request.url)
    if (url.pathname === '/health' && request.method === 'GET') return simple('DCO rooms v4',200)
    if (request.method !== 'GET' || request.headers.get('Upgrade')?.toLowerCase() !== 'websocket') {
      return simple('WebSocket required',426)
    }
    const match = pattern.exec(url.pathname)
    if (!match || Number(match[2]) > MAX_ID || url.search) return simple('Invalid room',400)
    const origin = request.headers.get('Origin')
    // Native clients have no browser origin. Never treat Origin as identity.
    if (origin && !String(env.WEB_ORIGINS || '').split(',').map(s=>s.trim()).includes(origin)) {
      return simple('Unknown game origin',403)
    }
    const id = env.TABLES.idFromName('v4/' + match[1])
    return env.TABLES.get(id).fetch(request)
  }
}

export class CashTable {
  constructor(state) {
    this.state = state
  }

  seat(id) {
    return this.state.getWebSockets(String(id)).find(ws => ws.readyState === 1)
  }

  fetch(request) {
    const [, , raw] = pattern.exec(new URL(request.url).pathname)
    const seat = Number(raw)
    const pair = new WebSocketPair()
    const [client, socket] = Object.values(pair)
    const host = this.seat(HOST)
    const reason = this.seat(seat) ? 'busy' :
      seat !== HOST && !host ? 'missing' :
      seat !== HOST && host.deserializeAttachment().sealed ? 'started' :
      this.state.getWebSockets().filter(s=>s.readyState===1).length >= MAX_SEATS ? 'full' : ''
    if (reason) {
      socket.accept()
      socket.send('!error:' + reason)
      socket.close(1000, reason)
    } else {
      const room = seat === HOST ? crypto.randomUUID() : host.deserializeAttachment().room
      this.state.acceptWebSocket(socket, [raw])
      socket.serializeAttachment({seat, room, sealed:false, since:Date.now(), count:0})
      if (seat !== HOST) host.send('!arrival:' + raw)
      socket.send('!ready')
    }
    return new Response(null,{status:101,webSocket:client})
  }

  webSocketMessage(socket, text) {
    // Bind every forwarded message to the sender's socket. Guests cannot
    // address other guests or inject control events into a different seat.
    if (typeof text !== 'string' || text.length > 4110) return socket.close(1009,'size')
    const data = socket.deserializeAttachment()
    const now = Date.now()
    if (now - data.since >= 5000) {data.since = now; data.count = 0}
    if (++data.count > (data.seat === HOST ? 450 : 100)) return socket.close(1008,'rate')
    if (text === '!seal' && data.seat === HOST) data.sealed = true
    socket.serializeAttachment(data)
    if (text === '!seal' && data.seat === HOST) return
    if (data.seat === HOST && /^!drop:[1-9]\d{0,9}$/.test(text)) {
      const id = Number(text.slice(6))
      const target = id === HOST ? null : this.seat(id)
      if (target && target.deserializeAttachment().room === data.room) {
        target.send('!left:1')
        target.close(1000,'left')
      }
      return
    }
    const separator = text.indexOf(':')
    const target = text.slice(0,separator)
    if (separator < 1 || !/^[1-9]\d{0,9}$/.test(target)) return socket.close(1008,'route')
    const to = Number(target)
    if (to > MAX_ID || (to === HOST) === (data.seat === HOST)) return socket.close(1008,'recipient')
    const payload = text.slice(separator+1)
    if (!payload.startsWith('{') || encoder.encode(payload).length > 4096) return socket.close(1009,'payload')
    const destination = this.seat(to)
    if (destination && destination.deserializeAttachment().room === data.room) {
      destination.send(data.seat + ':' + payload)
    }
  }

  disconnect(socket) {
    const data = socket.deserializeAttachment()
    if (!data || data.left) return
    data.left = true
    socket.serializeAttachment(data)
    if (data.seat === HOST) {
      for (const peer of this.state.getWebSockets()) {
        if (peer.readyState === 1 && peer !== socket && peer.deserializeAttachment().room === data.room) {
          peer.send('!left:1')
          peer.close(1000,'ended')
        }
      }
    } else {
      const host = this.seat(HOST)
      if (host && host.deserializeAttachment().room === data.room) host.send('!left:' + data.seat)
    }
  }

  webSocketClose(socket) {
    this.disconnect(socket)
    if (socket.readyState !== 3) socket.close(1000,'ended')
  }

  webSocketError(socket) {
    this.disconnect(socket)
    if (socket.readyState !== 3) socket.close(1011,'network')
  }
}
