// Two real browsers. --relay requires a room-service build and checks WebSocket
// traffic. The legacy build uses PeerJS Cloud and Google STUN.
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
    const state = window.probe = {sent:[],opens:0,closed:false,code:'',relay:false,sealed:false}
    window.WebSocket = class extends WebSocket {
      constructor(...args) {
        super(...args)
        const link=new URL(args[0])
        const relay=link.pathname.match(/^\/v4\/([A-HJ-NP-Z2-9]{7})\/(\d+)$/)
        if(relay) {
          state.opens++
          state.relay=true
          if(relay[2]==='1') state.code=relay[1]
          this.addEventListener('close',()=>state.closed=true)
          return
        }
        if(!link.hostname.endsWith('peerjs.com')) return
        state.opens++
        const id=link.searchParams.get('id') || ''
        if(!id.includes('-seat-')) state.code=id.split('-').pop()
        this.addEventListener('close',()=>state.closed=true)
      }
      send(data) {
        if(state.relay && typeof data==='string') {
          if(data==='!seal') state.sealed=true
          if(/^\d+:[{]/.test(data))state.sent.push(JSON.parse(data.slice(data.indexOf(':')+1)))
        }
        return super.send(data)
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
  await click(p,297,52) // skip the sample ticket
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
  await click(phone,265,510)
  await shot(phone,'rtc-hard')
  await click(phone,102,617)
  await click(phone,308,351)
  await shot(phone,'rtc-cooldown')
  await click(phone,231,620,1100)
  await phone.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.cooldown===5000))
  await laptop.setViewportSize({width:360,height:800})
  await laptop.waitForTimeout(790)
  await click(laptop,252,154)
  await shot(laptop,'rtc-settings-guest')
  await click(laptop,175,615)
  await type(laptop,140,501,'Draw a cat.')
  await click(laptop,175,743)
  await phone.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.rows[1]?.ready))
  await type(phone,122,504,'Draw a duck.')
  await click(phone,175,743)
  await click(phone,190,740,1100)
  const relay=await phone.evaluate(()=>probe.relay)
  if(process.argv.includes('--relay'))assert(relay,'Relay not selected')
  if(relay)await phone.waitForFunction(()=>probe.sealed)
  for (const p of [phone,laptop]) {
    if (relay) assert(await p.evaluate(()=>probe.relay&&!probe.closed&&!window.Peer))
    else await p.waitForFunction(()=>probe.closed)
    assert(!await p.evaluate(()=>JSON.stringify(probe.sent).includes('Draw')), 'Dare left before victory')
  }
  await click(laptop,180,480,1450)
  await click(laptop,98,734)
  await phone.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.rows[1]?.last>0))
  await phone.waitForTimeout(980)
  await shot(phone,'rtc-score')
  if (process.argv.includes('--shop')) await exerciseShop(phone,laptop)
  assert.deepEqual(errors,[])
  console.log('Two processes, compact code, private votes and a synchronized roll passed via',relay?'WebSocket relay':'WebRTC')
}

async function exerciseShop(host,guest) {
  // Only the real UI generates commands. Observe the tables the host sends
  // over the data channel, including the rejected buyer's eventual retry.
  const state = ()=>host.evaluate(()=>probe.sent.filter(v=>v.kind==='table').at(-1))
  async function savePoints(p,seat) {
    for(let i=0;i<40;i++){
      const row=(await state()).rows[seat]
      if(row.spinning){await p.waitForTimeout(600);continue}
      if(row.outcome && row.points>=5){
        assert.equal(row.bucks,0,'Auto-exchanged points')
        await click(p,87,61,1200)
        await shot(p,'wallet-'+seat)
        return
      }
      if(row.outcome) await click(p,175,733,900)
      else if(!row.target) await click(p,174,480,1650)
      else if(row.total>0 && (row.total>=5 || row.target-row.total<6)) await click(p,252,736,1150)
      else await click(p,93,738,1560)
    }
    throw new Error('Could not bank enough points for a ticket')
  }
  await savePoints(guest,1)
  await savePoints(host,0)
  const before = await state()
  await click(guest,180,297,1120)
  let sold = await state()
  assert.equal(sold.rows[1].points,0)
  assert.equal(sold.rows[1].bucks,before.rows[1].points*2)
  assert.equal(sold.purchases,0)
  await click(guest,97,655,550)
  await host.waitForFunction(()=>probe.sent.some(v=>v.kind==='table' && v.purchases===1))
  await shot(host,'other-sale')
  await click(host,179,297,600)
  await click(host,98,658,260)
  await shot(host,'trade-during-delay')
  sold=await state()
  assert.equal(sold.purchases,1,'Host bypassed the lock')
  assert.equal(sold.rows[1].tickets,before.rows[1].tickets+1)
  assert.equal(sold.rows[1].bucks,before.rows[1].points*2-10)
  assert.equal(sold.rows[0].bucks,before.rows[0].points*2,'Trading blocked during a sale')
  assert.equal(sold.rows[0].tickets,before.rows[0].tickets)
  assert(sold.remaining>0 && sold.remaining<5000,'Expected one running countdown')
  await host.waitForTimeout(5150)
  await shot(host,'shop-reopened')
  await click(host,98,658,740)
  const retry=await state()
  assert.equal(retry.purchases,2)
  assert.equal(retry.rows[0].tickets,before.rows[0].tickets+1)
  assert.equal(retry.rows[0].bucks,before.rows[0].points*2-10)
  await shot(guest,'guest-locked')
  await click(guest,181,738,820)
  await click(guest,171,482,1500)
  const active=(await state()).rows[1]
  assert(active.target>=4 && active.target<=25)
  await click(guest,87,61,850)
  await click(guest,180,737,910)
  const resumed=(await state()).rows[1]
  assert.deepEqual(resumed,active,'Shop consumed an active ticket')
  await shot(guest,'guest-return')
  console.log('Two live shoppers, manual trades, shared pause in both directions and resume passed')
}

run().catch(e=>{console.error(e,errors);process.exitCode=1})
  .finally(()=>Promise.all(browsers.map(browser=>browser.close())))
