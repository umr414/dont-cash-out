// Opt-in integration test. Connects to PeerJS Cloud and Google STUN.
// Two browser processes exercise the shipped UI and exchange real WebRTC data.
const {chromium} = require('playwright')
const assert = require('node:assert/strict')
const fs = require('node:fs/promises')
const path = require('node:path')

const url = process.argv[2] || 'http://127.0.0.1:8759/'
const output = path.join(__dirname,'..','builds','review-nearby')
const errors = []
const browsers = []
const shot = (p,name) => p.screenshot({path:path.join(output,name+'.png'),scale:'css'})
const click = async (p,x,y,delay=670) => {
  if (p.touch) await p.touchscreen.tap(x,y)
  else await p.mouse.click(x,y)
  await p.waitForTimeout(delay)
}
const type = async (p,x,y,value) => {
  await click(p,x,y,280)
  // Godot only creates a keyboard proxy on touch devices.
  if(p.touch) await p.locator('input:focus,textarea:focus').waitFor({state:'attached',timeout:4000})
  await p.keyboard.type(value,{delay:35})
  await p.waitForTimeout(240)
}

async function open(touch) {
  const browser = await chromium.launch({channel:'chromium',headless:true,
    args:['--enable-gpu','--enable-unsafe-swiftshader','--disable-renderer-backgrounding']})
  browsers.push(browser)
  const p = await browser.newPage({viewport:{width:360,height:800},isMobile:touch,
    hasTouch:touch,deviceScaleFactor:touch ? 1.5 : 1})
  p.touch = touch
  p.on('pageerror',e=>errors.push(e.message))
  p.on('console',m=>{if (/SCRIPT ERROR|ERROR:|SHADER ERROR/.test(m.text())) errors.push(m.text())})
  await p.addInitScript(()=>{
    const state = window.probe = {sent:[],opens:0,closed:false,code:''}
    window.WebSocket = class extends WebSocket {
      constructor(...args) {
        super(...args)
        const link=new URL(args[0])
        if(!link.hostname.endsWith('peerjs.com')) return
        state.opens++
        const id=link.searchParams.get('id') || ''
        if(!id.includes('-seat-')) state.code=id.split('-').pop()
        this.addEventListener('close',()=>state.closed=true)
      }
    }
    // Observe already-serialized commands without mocking discovery or delivery.
    const send=RTCDataChannel.prototype.send
    RTCDataChannel.prototype.send=function(data) {
      const text=typeof data==='string' ? data : new TextDecoder().decode(data)
      const payload=JSON.parse(text)
      if (typeof payload==='string') state.sent.push(JSON.parse(payload))
      return send.call(this,data)
    }
  })
  await p.goto(url,{waitUntil:'domcontentloaded',timeout:120000})
  await p.locator('#load').waitFor({state:'hidden',timeout:100000})
  await p.waitForTimeout(700)
  await click(p,275,584) // dismiss the first-launch guide
  await click(p,182,591)
  assert.deepEqual(await p.evaluate(()=>[probe.opens,!!window.Peer]),[0,false])
  return p
}

async function run() {
  await fs.mkdir(output,{recursive:true})
  const phone=await open(true)
  const laptop=await open(false)
  await laptop.setViewportSize({width:1080,height:730})
  await type(phone,180,429,'Ada')
  await click(phone,173,524)
  await phone.waitForFunction(()=>probe.code.length===7)
  const code=await phone.evaluate(()=>probe.code)
  assert.match(code,/^[A-HJ-NP-Z2-9]{7}$/)
  await shot(laptop,'rtc-entry')
  await type(laptop,765,280,'Rey')
  await click(laptop,806,530)
  await type(laptop,720,371,(code.slice(0,3)+' '+code.slice(3)).toLowerCase())
  await shot(laptop,'rtc-code')
  await click(laptop,840,528)
  await phone.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.rows[1]?.nick==='Rey'))
  await phone.waitForTimeout(650)
  await shot(phone,'rtc-phone')
  await shot(laptop,'rtc-laptop')
  await click(phone,252,154)
  await shot(phone,'rtc-rules')
  await click(phone,265,463)
  await shot(phone,'rtc-hard')
  await click(phone,102,579)
  await click(phone,102,579)
  await laptop.setViewportSize({width:360,height:800})
  await laptop.waitForTimeout(790)
  await type(laptop,140,501,'Draw a cat.')
  await click(laptop,175,743)
  await phone.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.rows[1]?.ready))
  await type(phone,122,504,'Draw a duck.')
  await click(phone,175,743)
  await click(phone,190,740,1100)
  for (const p of [phone,laptop]) {
    await p.waitForFunction(()=>probe.closed)
    assert(!await p.evaluate(()=>JSON.stringify(probe.sent).includes('Draw')), 'Dare left before victory')
  }
  await click(laptop,180,480,1450)
  await click(laptop,98,734)
  await phone.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.rows[1]?.last>0))
  await phone.waitForTimeout(980)
  await shot(phone,'rtc-score')
  assert.deepEqual(errors,[])
  console.log('Two processes, compact code, private votes and a direct roll after signaling closed passed')
}

run().catch(e=>{console.error(e,errors);process.exitCode=1})
  .finally(()=>Promise.all(browsers.map(browser=>browser.close())))
