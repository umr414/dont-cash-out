// Web-only room setup. No network activity until the player hosts or joins.
// A local Android invite always stays on the phone's HTTP/WebSocket pair.
window.cashNearby = (() => {
  const ROOM = /^[A-HJ-NP-Z2-9]{7}$/
  const LOBBY = 'umr414-dco-2-'
  const SETUP_MS = 18000
  const inbox = []
  let current, loading

  function guestAddress() {
    return location.protocol === 'http:' && location.port === '41481' ? location.hostname : ''
  }
  function onlineRooms() {
    return !guestAddress() && location.protocol !== 'file:' &&
      new URLSearchParams(location.search).get('tabs') !== '1'
  }
  function loadLibrary() {
    if (window.Peer) return Promise.resolve()
    if (!loading) loading = new Promise((resolve, reject) => {
      const script = document.createElement('script')
      script.src = 'peerjs.min.js'
      script.onload = () => window.Peer ? resolve() : reject()
      script.onerror = reject
      document.head.append(script)
    }).catch(() => {
      loading = null
      throw new Error('PeerJS unavailable')
    })
    return loading
  }
  function receive(room, id, message) {
    if (room !== current || typeof message !== 'string' || message.length > 4096) return
    if (inbox.length < 192) inbox.push(id + ':' + message)
  }
  function status(room, event) {
    if (room === current) inbox.push('!' + event)
  }
  function send(to, body) {
    const room = current
    if (!room) return
    if (room.tabs) {
      room.tabs.postMessage({from:room.seat, to, body})
      return
    }
    const link = room.links.get(to)
    if (link?.open) link.send(body)
  }
  function close() {
    const room = current
    current = null
    inbox.length = 0
    if (!room) return
    clearTimeout(room.retry)
    room.tabs?.close()
    room.peer?.destroy()
    room.links.clear()
  }
  function openTabs(room) {
    const tabs = new BroadcastChannel('dont-cash-out/preview-2/' + room.code)
    room.tabs = tabs
    tabs.onmessage = event => {
      const {from, to, body} = event.data || {}
      if ((to === room.seat || (to === 0 && from === 1)) && Number.isSafeInteger(from)) {
        receive(room, from, body)
      }
    }
  }

  // Only the socket that owns a seat can submit commands for it. Guest IDs
  // are opaque integers. Player names are sent through the data channel.
  function attach(room, link, id) {
    if (current !== room || room.sealed || !Number.isSafeInteger(id) ||
        id < (room.host ? 2 : 1) || id > 0x3fffffff ||
        room.links.has(id) || room.links.size >= 7 || link.serialization !== 'json') {
      link.close()
      return
    }
    room.links.set(id,link)
    const timer = setTimeout(() => {
      if (room === current && room.links.get(id) === link && !link.open) drop()
    }, SETUP_MS)
    let active = false
    function drop() {
      clearTimeout(timer)
      if (current !== room || room.links.get(id) !== link) return
      room.links.delete(id)
      if (active) status(room, 'left:' + id)
      else if (!room.host) status(room,'error:reach')
      link.close()
    }
    link.on('open', () => {
      clearTimeout(timer)
      if (room !== current || room.links.get(id) !== link) return
      active = true
      if (!room.host) {
        room.started = true
        status(room,'ready')
      } else status(room,'arrival:' + id)
    })
    link.on('data', message => {
      if (active && room.links.get(id) === link) receive(room,id,message)
    })
    link.on('close',drop)
    link.on('error',drop)
  }
  async function openRoom(room) {
    try {
      await loadLibrary()
      if (room !== current) return
      const id = room.host ? LOBBY + room.code :
        LOBBY + 'seat-' + crypto.getRandomValues(new Uint32Array(4)).join('-')
      // Deliberately omit TURN. The setup services never relay game traffic.
      const peer = new Peer(id, {
        secure:true, debug:0,
        config:{iceServers:[{urls:'stun:stun.l.google.com:19302'}]}
      })
      room.peer = peer
      peer.on('error', error => {
        if (room !== current || room.sealed) return
        if (room.started && !peer.destroyed && error.type !== 'unavailable-id') return
        const reason = error.type === 'peer-unavailable' ? 'missing' :
          error.type === 'unavailable-id' ? 'busy' : 'service'
        status(room,'error:' + reason)
      })
      peer.on('open', () => {
        if (room !== current || room.sealed) return
        clearTimeout(room.retry)
        if (room.started) return
        if (room.host) {
          room.started = true
          status(room,'ready')
        } else {
          const link = peer.connect(LOBBY + room.code, {
            serialization:'json', reliable:true, metadata:{seat:room.seat}
          })
          if (link) attach(room,link,1)
          else status(room,'error:reach')
        }
      })
      peer.on('connection', link => {
        if (room.host) attach(room,link,link.metadata?.seat)
        else link.close()
      })
      peer.on('call', call => call.close())
      peer.on('disconnected', () => {
        if (room !== current || room.sealed || !room.host || !room.started) return
        clearTimeout(room.retry)
        room.retry = setTimeout(() => {
          if (room !== current || room.sealed || !peer.disconnected) return
          try { peer.reconnect() } catch { status(room,'error:service') }
        },1100)
      })
    } catch { status(room,'error:service') }
  }
  function open(code, id) {
    close()
    const room = {code,seat:id,host:id === 1,links:new Map(),started:false,sealed:false}
    current = room
    try {
      if (code.length === 5 && !guestAddress() && !onlineRooms()) openTabs(room)
      else if (onlineRooms() && ROOM.test(code) && window.RTCPeerConnection) openRoom(room)
      else { close(); return false }
      return true
    } catch { close(); return false }
  }
  function seal() {
    // At the deal, the table is fixed. Release the public ID and keep the
    // already-negotiated peer data channels for all rolls and reveals.
    if (!current?.peer || current.sealed) return
    current.sealed = true
    clearTimeout(current.retry)
    if (!current.peer.disconnected) current.peer.disconnect()
  }
  window.addEventListener('pagehide', () => {
    if (current?.tabs) send(current.host ? 0 : 1, '{"kind":"bye"}')
    close()
  })
  return {
    guestAddress, onlineRooms,
    invitation() {
      const raw = location.hash.slice(1)
      if (!/^[A-HJ-NP-Z2-9]{6,8}(?:[.][a-zA-Z0-9_%-]{1,40})?$/.test(raw)) return ''
      const online = ROOM.test(raw.split('.')[0])
      return (guestAddress() ? !online : online && onlineRooms()) ? raw : ''
    },
    follow(url,nick) {
      const target = url + '.' + encodeURIComponent(nick)
      if (window.top === window) location.assign(target)
      else window.open(target,'_blank','noopener,noreferrer')
    },
    keyboardInset() {
      const v = window.visualViewport
      return v ? Math.max(0,(innerHeight-v.height)/innerHeight) : 0
    },
    open, send, close, seal, take: () => inbox.shift() || '',
    drop(id) { current?.links.get(id)?.close() }
  }
})()
