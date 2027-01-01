// UI for browser-only features. The game owns the wallet, its validation
// and the final commit. No data is uploaded or put in a URL.
window.cashPocket = (() => {
  if (location.protocol === 'file:' || window.cashNearby.guestAddress() ||
      typeof HTMLDialogElement === 'undefined') return null
  const direct = window.top === window
  // Reuse the four printing plates from the splash screen. Give their local
  // references a unique prefix so the two SVGs cannot shadow each other.
  const paper = document.getElementById('paper')?.cloneNode(true)
  if (paper) {
    paper.id = 'save-paper'
    for (const pattern of paper.querySelectorAll('pattern')) pattern.id = 'save-' + pattern.id
    for (const layer of paper.querySelectorAll('rect')) {
      layer.setAttribute('fill',layer.getAttribute('fill').replace('#','#save-'))
    }
  }
  const installed = () => navigator.standalone === true || matchMedia('(display-mode: standalone)').matches
  const canonical = 'https://umr414.github.io/dont-cash-out/'
  const directory = new URL('./', location.href).href
  const canInstall = direct && window.isSecureContext && new URLSearchParams(location.search).get('tabs') !== '1'
  const limit = 4096
  let offline = '', review, update = () => {}

  if (canInstall) {
    const link = document.createElement('link')
    link.rel = 'manifest'
    link.href = 'manifest.webmanifest'
    document.head.append(link)
  }

  function status(value) {
    offline = value
    update()
  }

  async function check(registration) {
    if (registration.scope !== directory || !registration.active) return
    const channel = new MessageChannel()
    const complete = await new Promise(resolve => {
      const timer = setTimeout(() => resolve(false), 4500)
      channel.port1.onmessage = e => { clearTimeout(timer); resolve(e.data === true) }
      registration.active.postMessage('offline-check', [channel.port2])
    })
    channel.port1.close()
    status(complete ? 'Solo and Pass & Play are ready offline.' : 'Go online and reload to finish the offline copy.')
  }

  async function ready() {
    if (!canInstall) return
    try {
      // Some browsers give installed games stronger storage protection.
      // Never rely on that permission or request it inside a third-party frame.
      if (installed() && navigator.storage?.persist) navigator.storage.persist().catch(() => {})
      if (!navigator.serviceWorker) return
      status('Preparing offline play…')
      const sw = navigator.serviceWorker
      const registration = await sw.register('./sw.js', {scope:'./', updateViaCache:'none'})
      const pending = registration.installing
      if (pending) pending.addEventListener('statechange', () => {
        if (pending.state === 'redundant' && !registration.active) status('Offline copy failed. Reload while online.')
        if (pending.state === 'activated') check(registration).catch(() => {})
      })
      if (registration.active) await check(registration)
    } catch { status('Offline play is unavailable here.') }
  }

  function manage(text, reply) {
    if (review || typeof reply !== 'function') return false
    const wallet = JSON.parse(text)
    const dialog = document.createElement('dialog')
    dialog.id = 'cash-saves'
    dialog.setAttribute('aria-labelledby','cash-title')
    if (wallet.dark) dialog.className = 'dark'
    dialog.innerHTML = `
      <style>
        @font-face {font-family:DCODisplay;src:url('LilitaOne-Regular.ttf')}
        @font-face {font-family:DCOBody;src:url('Barlow-SemiBold.ttf')}
        #cash-saves {background:#fef6dd;color:black;padding:22px;width:min(350px,90vw);max-height:88vh;
          max-height:calc(100dvh - 46px - env(safe-area-inset-top) - env(safe-area-inset-bottom));
          border:3px solid black;border-radius:12px;box-shadow:4px 5px black;font:16px/1.28 DCOBody,sans-serif;
          text-align:center;overscroll-behavior:contain;touch-action:pan-y;overflow-y:auto}
        #cash-saves.dark {background:#212e46;color:white}
        #cash-saves #save-paper {position:absolute;inset:0;width:100%;height:100%;z-index:1;pointer-events:none;
          mix-blend-mode:overlay;opacity:.82}
        #cash-saves::backdrop {background:rgba(0,0,0,.67)}
        #cash-saves * {touch-action:pan-y}
        #cash-saves h2 {font:34px/1 DCODisplay,sans-serif;text-transform:uppercase;margin:0 0 12px}
        #cash-saves p {margin:10px 0;overflow-wrap:anywhere}
        #cash-saves :is(button,a,summary) {cursor:pointer;touch-action:manipulation}
        #cash-saves :is(button,a) {display:flex;justify-content:center;align-items:center;border:3px solid black;
          min-height:49px;background:#a0c5c6;color:black;font:19px/1 DCODisplay,sans-serif;text-decoration:none;
          text-transform:uppercase;border-radius:9px;padding:6px 4px;box-shadow:2px 3px black;width:100%}
        #cash-saves :is(button,a):active {transform:translate(2px,3px);box-shadow:none}
        #cash-saves [hidden] {display:none}
        #cash-saves .pair {display:flex;gap:12px;margin:18px 0 13px}
        #cash-saves .go {background:#edd600}
        #cash-saves summary {padding:12px 0;text-decoration:underline}
        #cash-saves .stamp {font:18px/1.16 DCODisplay,sans-serif;letter-spacing:.15px;border-block:2px dashed currentColor;padding:10px 0}
        #cash-saves textarea {width:100%;min-height:70px;border:2px solid black;resize:vertical;
          border-radius:6px;padding:6px;touch-action:pan-y;user-select:text}
        #cash-saves :focus-visible {outline:3px solid #e1202d;outline-offset:3px}
        #cash-saves [role=alert]:not(:empty) {background:#edd600;color:black;padding:8px;border:2px solid black}
        @media (min-width:580px) and (max-height:510px) {
          #cash-saves {width:min(675px,92vw);font-size:15px;padding:15px 18px;
            max-height:calc(100dvh - 22px - env(safe-area-inset-top) - env(safe-area-inset-bottom))}
          #cash-saves h2 {font-size:28px;margin-bottom:7px}
          #cash-saves #wallet:not([hidden]) {display:grid;grid-template-columns:1.1fr 1fr;gap:4px 19px;align-items:center}
          #cash-saves p,#cash-saves .pair {margin:4px 0}
          #cash-saves .stamp {padding:6px 0}
          #cash-saves summary {padding:9px 0}
          #cash-saves #wallet :is(button,a) {min-height:44px;font-size:17px}
        }
        @media (prefers-reduced-motion:no-preference) {
          #cash-saves[open] {animation:dco-pop .18s cubic-bezier(.33,1,.68,1)}
          @keyframes dco-pop {from {opacity:0;transform:translateY(6px)}to {opacity:1;transform:translateY(0)}}
        }
      </style>
      <h2 id="cash-title">Game saves</h2>
      <section id="wallet">
        <div>
        <p id="current" class="stamp"></p>
        <p id="storage"></p>
        <p id="offline" hidden></p>
        <p id="install"></p>
        <a id="open" target="_blank" rel="noopener noreferrer" hidden>Open standalone game</a>
        </div>
        <div>
        <input type="file" id="picker" accept=".json,application/json" hidden>
        <div class="pair">
          <button id="export">Save file</button>
          <button id="import">Load file</button>
        </div>
        <details>
          <summary>Copy or paste a save code</summary>
          <textarea id="code" aria-label="Save code" rows="3" placeholder="Paste a save code here" autocapitalize="off" autocomplete="off" spellcheck="false"></textarea>
          <div class="pair">
            <button id="copy">Copy mine</button>
            <button id="read">Check code</button>
          </div>
          <p role="status"></p>
        </details>
        <p role="alert"></p>
        <button class="go" id="close">Done</button>
        </div>
      </section>
      <section id="restore" hidden>
        <p>This replaces your solo progress and settings on this device.</p>
        <p>Current save</p><p id="before" class="stamp"></p>
        <p>From backup</p><p id="after" class="stamp"></p>
        <div class="pair">
          <button id="cancel">Cancel</button>
          <button id="accept" class="go">Restore</button>
        </div>
      </section>`
    const find = sel => dialog.querySelector(sel)
    const click = (sel, action) => { find(sel).onclick = action }
    const summary = s => [
      s.bucks + ' bucks', s.points + ' pts', s.tickets + (s.tickets === 1 ? ' ticket' : ' tickets'),
      s.card?.target ? 'Run ' + s.card.total + '/' + s.card.target : ''
    ].filter(Boolean).join(' · ')
    const issue = find('[role=alert]')
    const code = find('#code')
    const picker = find('#picker')
    const running = installed()
    const storage = find('#storage')
    find('#current').textContent = find('#before').textContent = summary(wallet)
    update = () => {
      find('#offline').hidden = !offline
      find('#offline').textContent = offline
    }
    update()
    let writable = false
    try {
      localStorage.setItem(saveKey + '.test', '1')
      localStorage.removeItem(saveKey + '.test')
      writable = true
    } catch {}
    if (!writable) storage.textContent = direct
      ? 'Browser storage is blocked. Save a file or copy your code before leaving.'
      : 'Browser storage is blocked. Save a file or copy your code, then load it in the standalone game.'
    else if (!direct) storage.textContent = 'Embedded games can lose saves. Back up here, then load the file in the standalone game.'
    else storage.textContent = 'Progress saves here on this device. Keep a backup before switching apps or clearing site data.'
    const ios = /iPhone|iPod|iPad/.test(navigator.userAgent) ||
      (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
    if (!direct) {
      find('#open').hidden = false
      find('#open').href = canonical
    } else if (canInstall && !running) {
      find('#install').textContent = ios
        ? 'In Safari, tap Share → Add to Home Screen. Open as a web app, then load your backup there.'
        : 'To install, choose Install app or Add to Home Screen in your browser menu.'
    }
    let observer
    const dismiss = how => {
      if (!dialog.isConnected) return
      observer?.disconnect()
      review = null
      update = () => {}
      dialog.close()
      dialog.remove()
      document.getElementById('canvas').focus({preventScroll:true})
      reply(how)
    }
    const flip = confirm => {
      find('#cash-title').textContent = confirm ? 'Restore save?' : 'Game saves'
      find('#wallet').hidden = confirm
      find('#restore').hidden = !confirm
      find(confirm ? '#cancel' : '#close').focus({preventScroll:true})
      dialog.scrollTop = 0
    }
    review = value => {
      if (!value) {
        issue.textContent = 'Invalid backup. Your current game is unchanged.'
        issue.scrollIntoView({block:'nearest'})
        return
      }
      find('#after').textContent = summary(JSON.parse(value))
      flip(true)
    }
    const examine = raw => {
      if (!dialog.isConnected || find('#wallet').hidden) return
      issue.textContent = ''
      if (!raw || raw.length > limit) return review('')
      reply('review', raw)
    }
    click('#export', () => {
      const file = new Blob([text], {type:'application/json'})
      const link = document.createElement('a')
      link.href = URL.createObjectURL(file)
      link.download = 'DontCashOut-' + new Date().toISOString().slice(0,10) + '.json'
      link.hidden = true
      dialog.append(link)
      link.click()
      link.remove()
      setTimeout(() => URL.revokeObjectURL(link.href),60000)
    })
    click('#import', () => { picker.value = ''; picker.click() })
    picker.onchange = async () => {
      const file = picker.files[0]
      if (!file) return
      try { examine(file.size <= limit ? await file.text() : '') }
      catch { examine('') }
    }
    click('#copy', async () => {
      code.value = 'DCO1-' + btoa(text)
      code.focus()
      code.select()
      const notice = find('[role=status]')
      try { await navigator.clipboard.writeText(code.value); notice.textContent = 'Save code copied.' }
      catch { notice.textContent = 'Select the code and copy it manually.' }
    })
    click('#read', () => {
      const value = code.value.replace(/\s/g,'')
      let raw = ''
      try { if (value.startsWith('DCO1-') && value.length < 5500) raw = atob(value.slice(5)) } catch {}
      examine(raw)
    })
    click('#close', () => dismiss('close'))
    click('#accept', () => dismiss('apply'))
    click('#cancel', () => flip(false))
    dialog.oncancel = event => {
      event.preventDefault()
      if (find('#wallet').hidden) flip(false)
      else dismiss('close')
    }
    document.body.append(dialog)
    dialog.showModal()
    if (paper && wallet.halftone && typeof ResizeObserver !== 'undefined') {
      dialog.append(paper)
      observer = new ResizeObserver(() => {
        const pitch = Math.max(4 / devicePixelRatio, Math.min(innerWidth, innerHeight) / 72)
        paper.setAttribute('viewBox', '0 0 ' + dialog.clientWidth / pitch + ' ' + dialog.clientHeight / pitch)
      })
      observer.observe(dialog)
    }
    return true
  }

  return {ready, manage, review: value => review?.(value)}
})()
