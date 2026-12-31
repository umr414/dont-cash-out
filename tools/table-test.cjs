// Run against a preview export. No network permissions or persisted accounts needed.
// Use actual touch and keyboard input. Observe public room traffic to check privacy.
const { chromium } = require('playwright')
const assert = require('node:assert/strict')
const path = require('node:path')
const fs = require('node:fs/promises')

const base = new URL(process.argv[2] || 'http://127.0.0.1:8759/')
base.searchParams.set('tabs','1')
const proof = path.join(__dirname,'..','builds','review-nearby')
const key = 'dont-cash-out.preview.wallet.v1'
const errors = []
const wait = (p,ms) => p.waitForTimeout(ms)
const tap = async (p,x,y,ms=620) => {
  await p.touchscreen.tap(x,y)
  await wait(p,ms)
}
const shot = (p,title) => p.screenshot({path:path.join(proof,title+'.png'),scale:'css'})
const write = async (p,x,y,text) => {
  await tap(p,x,y,280)
  await p.locator('input:focus, textarea:focus').waitFor({state:'attached',timeout:4000})
  await p.keyboard.type(text,{delay:27})
  await wait(p,240)
}
const read = p => p.evaluate(() => window.sent)
const open = async ctx => {
  const p = await ctx.newPage()
  p.on('pageerror',e=>errors.push(e.message))
  p.on('console',m=>{
    if (/SCRIPT ERROR|ERROR:|SHADER ERROR/.test(m.text())) errors.push(m.text())
  })
  await p.goto(base.href,{waitUntil:'domcontentloaded',timeout:100000})
  await p.locator('#load').waitFor({state:'hidden',timeout:90000})
  await wait(p,720)
  return p
}

async function run() {
  await fs.mkdir(proof,{recursive:true})
  const browser=await chromium.launch({channel:'chromium',headless:true,args:['--enable-gpu','--enable-unsafe-swiftshader']})
  try {
    const ctx=await browser.newContext({viewport:{width:360,height:800},deviceScaleFactor:1.5,isMobile:true,hasTouch:true})
    await ctx.addInitScript(()=>{
      window.sent = []
      window.BroadcastChannel = class extends BroadcastChannel {
        constructor(name) {
          super(name)
          window.room = name.split('/').pop()
        }
        postMessage(message) {
          window.sent.push(JSON.parse(message.body))
          super.postMessage(message)
        }
      }
    })
    const host = await open(ctx)
    await tap(host,277,585)
    const solo = await host.evaluate(k=>JSON.parse(localStorage.getItem(k)),key)
    assert.equal(solo.music,80)
    assert.equal(solo.dark,false)
    await shot(host,'browser-home')
    await tap(host,176,583)
    await write(host,146,430,'Ace')
    await tap(host,190,519,1170)
    const code=await host.evaluate(()=>window.room)
    assert.equal(code.length,5)
    const guest=await open(ctx)
    await tap(guest,176,583)
    await tap(guest,192,586)
    await write(guest,132,433,'Sky')
    await write(guest,143,492,code)
    await tap(guest,177,587,1200)
    await host.waitForFunction(()=>sent.some(v=>v.kind==='table' && v.rows.length===2))
    await write(guest,110,502,'Sing a weather forecast.')
    await tap(guest,171,747)
    await host.waitForFunction(()=>sent.some(v=>v.kind==='table' && v.rows[1]?.ready))
    assert(!(JSON.stringify(await read(guest))).includes('weather forecast'),'Private dare sent early')
    await shot(guest,'browser-ready')
    await host.close()
    await guest.waitForFunction(()=>!document.querySelector('textarea:focus'))
    await wait(guest,1700)
    await shot(guest,'browser-host-left')
    await tap(guest,174,519,1040)
    assert.notEqual(await guest.evaluate(()=>window.room),code,'Could not host a new table')
    await write(guest,87,489,'Give a smooch.')
    await tap(guest,180,733)
    await shot(guest,'browser-rehosted')
    assert.deepEqual(await guest.evaluate(k=>JSON.parse(localStorage.getItem(k)),key),solo)
    assert.deepEqual(errors,[])
    console.log('Two tabs, keyboard, Ready privacy, host exit, new table and isolated solo save passed')
  } finally {
    await browser.close()
  }
}

run().catch(e=>{console.error(e,errors);process.exitCode=1})
