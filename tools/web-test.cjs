// Production build tests, using touch, mouse, keyboard and screenshots.
// Use disposable browser contexts. Fixtures seed only the documented local save.
// Run "node tools/web-test.cjs [URL | --offline]" after the Godot export.
const {chromium} = require('playwright')
const sharp = require('sharp')
const assert = require('node:assert/strict')
const path = require('node:path')
const fs = require('node:fs/promises')
const {pathToFileURL} = require('node:url')
const base=path.join(__dirname,'..','builds')
const offline=process.argv[2]==='--offline'
const url=offline ? pathToFileURL(path.join(base,'Dont Cash Out.html')).href :
    process.argv[2] || 'http://127.0.0.1:8759/'
const proof=path.join(base,offline?'review-offline':url.includes('github.io')?'review-pages':'review')
const key='dont-cash-out.wallet.v1'
const issues=[]
const phone={viewport:{width:360,height:800},deviceScaleFactor:2,isMobile:true,hasTouch:true}
let browser, page, cdp
const wait = ms=>page.waitForTimeout(ms)
const tap = async (x,y,ms=540)=>{await page.touchscreen.tap(x,y);await wait(ms)}
const save = ()=>page.evaluate(k=>JSON.parse(localStorage.getItem(k)),key)
const card = (target,total=0,last=0,rolls=0,outcome=0)=>({target,total,last,rolls,outcome})
const open = async()=>{
  const response=await page.goto(url,{waitUntil:'domcontentloaded',timeout:120000})
  assert(response.ok(), 'HTTP '+response.status())
  await page.locator('#load').waitFor({state:'hidden',timeout:120000})
  await wait(490)
  assert.equal(await page.title(),"Don't Cash Out!")
  const viewport=await page.evaluate(()=>[innerWidth,innerHeight,document.body.scrollHeight,document.querySelector('#canvas').getBoundingClientRect().width])
  assert.deepEqual(viewport,[360,800,800,360])
}
async function fixture(values) {
  await page.evaluate(([k,changes])=>{
    localStorage.setItem(k, JSON.stringify({...JSON.parse(localStorage.getItem(k)),...changes}))
  },[key,values])
  await open()
}
async function picture(label) {
  const img=await page.screenshot({scale:'css',path:path.join(proof,label+'.png')})
  const {data,info}=await sharp(img).removeAlpha().raw().toBuffer({resolveWithObject:true})
  const pixel=(x,y)=>{
    const i=3*(Math.floor(y)*info.width+Math.floor(x))
    const [r,g,b]=[data[i],data[i+1],data[i+2]]
    if(r<55&&g<55&&b<55)return 'ink'
    if(r>205&&g>208&&b>177)return 'paper'
    if(r>163&&g<85&&b<94)return 'red'
    if(r>171&&g>155&&b<95)return 'yellow'
    if(r<189&&g>165&&b>170&&b-r>15)return 'blue'
    if(r>158&&b>138&&r-b<20)return 'silver'
    return 'edge'
  }
  function count(x,y,w,h,ink) {
    let total=0
    for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++) if(pixel(i,j)===ink)total++
    return total
  }
  return {pixel,count}
}
const contact=async(type,x,y)=>{
  const ended=type==='touchEnd' || type==='touchCancel'
  await cdp.send('Input.dispatchTouchEvent',{type,touchPoints:ended?[]:[{x,y,radiusX:4,radiusY:4,id:1}]})
  await wait(42)
}
async function touchRub(){
  await contact('touchStart',81,420)
  const first=await save()
  assert.equal(first.tickets,2,'First contact must consume exactly one')
  assert(first.card.target>=1 && first.card.target<=25)
  for(let x=85;x<=192;x+=18)await contact('touchMove',x,418+Math.sin(x*.043)*15)
  const rub=await picture('scratch-in-progress')
  assert(rub.count(83,401,96,38,'silver')<800,'Foil was not cut')
  assert(rub.count(233,389,48,73,'silver')>950,'Unrubbed foil disappeared')
  await contact('touchMove',277,452)
  await contact('touchEnd')
  await wait(1250)
  assert.deepEqual(await save(),first,'Scratching twice during a drag')
  return first
}

async function firstRun(){
  await open()
  const home=await picture('title')
  assert(home.count(31,90,295,140,'red')>8200,'Missing title plate')
  assert(home.count(76,297,200,190,'yellow')>6800,'Missing die illustration')
  assert(home.count(22,29,34,31,'ink')>100,'Sound icon missing')
  assert(home.count(30,630,300,55,'red')>7500,'Play not visible')
  await tap(41,43)
  assert.equal((await save()).sound,false)
  await tap(41,43)
  assert.equal((await save()).sound,true)
  await tap(316,44)
  await picture('guide')
  await tap(113,575)
  assert.equal((await save()).motion,false)
  await tap(113,575)
  assert.equal((await save()).motion,true)
  await tap(243,573)
  await tap(180,661)
  const ticket=await picture('scratch')
  assert(ticket.count(75,377,212,103,'silver')>10000,'Missing coating')
  assert.equal((await save()).tickets,3)
  await tap(91,520,120)
  assert.equal((await save()).tickets,3,'Touching the barcode spent a ticket')
  const first=await touchRub()
  const board=await picture('ready')
  assert(board.count(65,330,230,226,'yellow')>13000,'Missing 3D die')
  await tap(254,724)
  assert.deepEqual(await save(),first,'Cash out before rolling')
  await tap(38,68)
  await tap(236,743)
  await picture('inventory')
  await tap(155,747)
  await picture('shop-empty')
  await tap(93,657)
  assert.deepEqual(await save(),first,'Bought with no money')
  await tap(172,737)
  await tap(96,725,173)
  const mid=await save()
  assert.equal(mid.tickets,2)
  assert.equal(mid.card.target,first.card.target)
  assert.equal(mid.card.rolls,1)
  assert.equal(mid.card.total,mid.card.last)
  await picture('flight')
  await open()
  assert.deepEqual(await save(),mid,'Refreshing while rolling granted another turn')
  await picture('resume')
  if(mid.card.outcome===0) {
    await tap(254,732,35)
    await tap(254,732,660)
    const done=await save()
    assert.equal(done.points,mid.card.total)
    assert.equal(done.cashouts,1,'Double tap paid twice')
  }
  const settled=await save()
  assert(settled.card.outcome>0)
  await picture('receipt')
  await open()
  assert.deepEqual(await save(),settled,'Receipt was not idempotent')
  await tap(180,731)
  assert.equal((await save()).tickets,2)
  await tap(182,422,1370)
  const fresh=await save()
  assert.equal(fresh.tickets,1)
  assert.equal(fresh.card.total,0)
  await tap(182,422,1450)
  assert.equal((await save()).card.rolls,1,'A tap on the die must roll it')
  console.log('First run, controls, single-ticket lock and interrupted roll passed')
}

async function highTarget(){
  const bankIsReady=img=>img.count(195,692,130,64,'yellow')>2500
  await fixture({card:card(25),tickets:1})
  await contact('touchStart',95,739)
  await wait(1450)
  const first=await save()
  assert.equal(first.card.rolls,1,'Holding added a second result')
  assert(!bankIsReady(await picture('held')),'Hold ended before release')
  await page.setViewportSize({width:812,height:375})
  await wait(360)
  await picture('rotated')
  await page.setViewportSize({width:360,height:800})
  await contact('touchEnd')
  await wait(980)
  assert.deepEqual(await save(),first,'Release changed the committed face')
  assert(bankIsReady(await picture('released')),'Hold did not settle')

  for(let i=0;i<11;i++)await tap(95,731,85)
  const second=await save()
  assert.equal(second.card.rolls,2,'Repeated taps counted as separate throws')
  assert.equal(second.card.total,first.card.total+second.card.last)
  assert(!bankIsReady(await picture('retaps')),'Die stopped between quick taps')
  await wait(1000)
  assert(bankIsReady(await picture('after-retaps')),'Repeated taps did not settle')
  assert.deepEqual(await save(),second)

  // Press and hold again during the readable landing. This input must neither
  // extend the throw nor start a new one when the button becomes available.
  await page.mouse.click(91,734)
  await wait(445)
  await page.mouse.down()
  await wait(920)
  assert(bankIsReady(await picture('late-hold')),'Late press restarted the spin')
  await page.mouse.up()
  await wait(350)
  assert.equal((await save()).card.rolls,3,'Late press queued a new throw')
  await contact('touchStart',92,733)
  await wait(440)
  await contact('touchCancel')
  await wait(915)
  assert.equal((await save()).card.rolls,4,'Cancelled touch changed the number of throws')
  assert(bankIsReady(await picture('touch-cancel')),'Cancelled touch left the die spinning')

  await fixture({card:card(1)})
  await page.mouse.move(165,424)
  await page.mouse.down()
  await wait(1420)
  const end=await save()
  assert.equal(end.card.rolls,1)
  assert(end.card.outcome===2 || end.card.outcome===3)
  const pending=await picture('held-final')
  assert(pending.count(35,695,125,60,'red')>2800,'Terminal throw ended while held')
  assert(pending.count(199,695,122,60,'silver')>2400,'Terminal throw disclosed its outcome')
  await page.mouse.up()
  await wait(1500)
  assert.deepEqual(await save(),end,'Paid twice on release')
  await picture('held-receipt')

  await fixture({card:card(25),motion:false})
  await contact('touchStart',92,733)
  await wait(650)
  assert(!bankIsReady(await picture('still-held')))
  await contact('touchEnd')
  await wait(450)
  assert(bankIsReady(await picture('still-released')))
  assert.equal((await save()).card.rolls,1)
  await fixture({card:card(25,20,3,6),motion:true})
  await picture('decision')
  await page.mouse.move(160,428)
  await page.mouse.down()
  await page.mouse.move(167,232,{steps:4})
  await page.mouse.up()
  await wait(1540)
  assert.equal((await save()).card.rolls,7,'Flick did not roll')
  console.log('Hold, rotation, repeated taps, late input, single settlement, reduced motion and flick passed')
}

async function shop(){
  await fixture({card:{},points:46,earned:546,bucks:908,peak:928,tickets:0,perfects:9,cashouts:32,busts:11,best:40})
  await tap(180,668)
  await picture('shop')
  await tap(160,286,60)
  await tap(160,286,485)
  const money=await save()
  assert.deepEqual([money.bucks,money.points,money.peak],[1000,0,1000])
  await picture('milestone')
  await tap(86,664)
  await tap(250,656)
  const order=await save()
  assert.deepEqual([order.bucks,order.tickets,order.peak],[940,6,1000])
  await tap(37,63)
  await tap(245,740)
  await picture('stats')
  await page.keyboard.press('Escape')
  await wait(545)
  await tap(180,650)
  await tap(114,433,1260)
  assert.equal((await save()).tickets,5,'No play after the milestone')
  await fixture({card:{},points:2,earned:546,bucks:4,tickets:0})
  await tap(180,650)
  await picture('broke')
  await tap(89,650)
  await tap(89,650)
  const starter=await save()
  assert.deepEqual([starter.bucks,starter.points,starter.tickets],[4,2,1],'Free ticket reuse')
  await tap(179,741)
  await contact('touchStart',220,433)
  const consumed=await save()
  assert.equal(consumed.tickets,0)
  await open()
  assert.deepEqual(await save(),consumed,'Interrupted scratch lost its target')
  await tap(34,64)
  await tap(82,743)
  await tap(186,663)
  assert.deepEqual(await save(),consumed,'Took free ticket during a run')
  await tap(179,734)
  assert.deepEqual(await save(),consumed,'Changed run by returning from shop')
  console.log('Shop, trades, 1,000 milestone, recovery ticket and interrupted scratch passed')
}

async function states() {
  // Boundary outcomes are already settled here, so no awards should repeat.
  await fixture({card:card(12,12,2,4,2),points:24,earned:570,tickets:2})
  const hit=await picture('perfect')
  assert(hit.count(46,205,264,80,'yellow')>7000,'No perfect highlight')
  assert(hit.count(55,363,258,162,'red')>2950,'Missing perfect stamp')
  assert.equal((await save()).points,24)
  await fixture({card:card(1,5,5,1,3),tickets:1})
  const lost=await picture('bust')
  assert(lost.count(55,363,258,162,'red')>2850,'Missing bust stamp')
  await tap(180,732)
  await tap(36,68)
  await page.setViewportSize({width:320,height:568})
  await wait(440)
  await picture('compact')
  await tap(160,443)
  await picture('compact-ticket')
  await tap(160,315,1450)
  await picture('compact-die')
  await page.setViewportSize({width:390,height:932})
  await wait(540)
  await picture('tall')
  await page.setViewportSize({width:360,height:800})
  await wait(360)
  await page.evaluate(k=>{
    localStorage.setItem(k+'.previous',localStorage.getItem(k))
    localStorage.setItem(k,'{"v":1,"card":99}')
  },key)
  await open()
  await tap(36,68)
  await tap(39,44)
  assert.equal((await save()).tickets,0,'Failed to recover backup')
  console.log('Exact, bust, small/tall portrait layouts and damaged-save recovery passed')
}

async function run(){
  await fs.mkdir(proof,{recursive:true})
  browser=await chromium.launch({channel:'chromium',headless:true,args:['--enable-gpu','--enable-unsafe-swiftshader']})
  page=await browser.newPage(phone)
  cdp=await page.context().newCDPSession(page)
  page.on('pageerror',e=>issues.push(e.message.slice(0,230)))
  page.on('console',m=>{if(m.type()==='error')issues.push(m.text().slice(0,230))})
  await firstRun()
  await highTarget()
  if(!offline) {
    await shop()
    await states()
  }
  assert.deepEqual(issues,[],'Browser errors: '+issues.join('\n'))
  console.log('Passed:',url)
}
run().catch(async error=>{
  console.error(error,issues)
  if(page && !page.isClosed())await picture('failure').catch(()=>{})
  process.exitCode=1
}).finally(async()=>{if(browser)await browser.close()})
