// Production build tests, using touch, mouse, keyboard and screenshots.
// Use disposable browser contexts. Fixtures seed only the documented local save.
// Run "node tools/web-test.cjs [URL | --offline]" after the Godot export.
const {chromium,devices} = require('playwright')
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
// The settings paper keeps its own coordinates when the game behind it zooms.
const panel={effects:236,music:306,size:376,wobble:435,halftone:489,motion:543,dark:597,actions:656,confirm:592}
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
  // A common blank strip across title, settings and ticket. The print
  // should stay registered across transitions, even as the ink wobbles.
  const paper=Buffer.concat(Array.from({length:9},(_,row)=>{
    const start=3*((252+row)*info.width+95)
    return data.subarray(start,start+160*3)
  }))
  const blues=paper.filter((_,i)=>i%3===2)
  return {pixel,count,paper,paperRange:Math.max(...blues)-Math.min(...blues)}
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
  assert(first.card.target>=4 && first.card.target<=25)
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

// Check the exported pixels too. Layout tests cannot tell if the arrow ends up
// behind a panel, is painted in the wrong color, or vanishes during a fade.
function caption(frame,boxX,boxY,tailX,tailY,headX,headY) {
  assert(frame.count(boxX-75,boxY-24,150,48,'yellow')>2600,'Missing yellow narrator box')
  for(const [x,y] of [[tailX,tailY],[headX,headY]]) {
    assert(frame.count(x-8,y-7,16,14,'red')>125,'Missing or thin arrow near '+x+', '+y)
  }
}

async function firstRun(){
  await open()
  const intro=await picture('auto-guide')
  caption(intro,214,246,80,246,75,476)
  assert(intro.count(40,330,280,230,'yellow')>9000,'Fresh save did not start the practice ticket')
  await tap(183,440,1700)
  caption(await picture('practice-roll'),240,629,132,617,98,673)
  await tap(102,735,1500)
  caption(await picture('practice-choice'),120,629,230,617,262,673)
  await tap(102,735,1750)
  const example=await picture('practice-exact')
  caption(example,180,599,123,646,180,674)
  assert(example.count(40,360,280,165,'yellow')>5500,'No sample exact hit')
  await tap(183,735,800)
  caption(await picture('practice-trade'),180,414,246,368,180,333)
  await tap(180,295,760)
  const funded=await picture('practice-buy')
  caption(funded,240,569,132,556,98,612)
  assert(funded.count(28,630,132,50,'yellow')>1600,'Practice trade did not unlock a purchase')
  await tap(97,655,750)
  caption(await picture('practice-done'),180,626,123,673,180,700)
  await tap(181,735,780)
  const freshStart=await save()
  assert.deepEqual([freshStart.tickets,freshStart.points,freshStart.perfects,freshStart.seen_help],[3,0,0,true])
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
  const guide=await picture('guide')
  assert(guide.count(41,568,70,42,'yellow')>650 && guide.count(250,568,68,42,'blue')>680,'Try It and Got It colors')
  await tap(76,590,800)
  await tap(297,52)
  assert.deepEqual(await save(),freshStart,'Skipping a practice ticket changed the wallet')
  await tap(271,53)
  const printed=await picture('settings')
  assert(printed.paperRange>=6 && freshStart.halftone,'Missing color print')
  assert(printed.paper.equals(home.paper),'Print moved when opening settings')
  await tap(265,panel.wobble)
  const inkOff=await save()
  assert(!inkOff.wobble && inkOff.motion,'Wobble should be independent of roll motion')
  await tap(265,panel.halftone)
  const flat=await picture('settings-flat')
  assert(!(await save()).halftone && flat.paperRange<=1,'Halftone did not turn off')
  await tap(265,panel.dark)
  const slateFlat=await picture('slate-flat')
  assert(slateFlat.paper.every((v,i)=>Math.abs(v-[33,46,70][i%3])<=1),'Slate changed when print was off')
  await tap(265,panel.halftone)
  const slate=await picture('slate-settings')
  assert(slate.paperRange>=12,'Missing dark paper halftone')
  await tap(270,panel.actions)
  const darkHome=await picture('slate-home')
  assert(slate.paper.equals(darkHome.paper),'Dark paper moved between settings and home')
  await tap(271,53)
  await tap(265,panel.dark)
  await tap(265,panel.motion)
  assert.equal((await save()).motion,false)
  await tap(265,panel.motion)
  await tap(265,panel.wobble)
  await tap(270,panel.actions)
  assert.deepEqual(await save(),freshStart,'Opening settings changed the wallet')
  await tap(180,661)
  const ticket=await picture('scratch')
  assert(ticket.paper.equals(home.paper),'Print moved after returning to the game')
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
  return home.paper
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
  // The page was replaced while a finger was down. Release the same CDP
  // contact so Chromium delivers subsequent drags to the new document.
  await contact('touchEnd')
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

async function preferences(originalPaper){
  await fixture({card:card(25,11,5,3),tickets:7,points:42,earned:452,bucks:800,peak:1100,
    busts:2,perfects:6,cashouts:18,best:46,gui_size:100,effects:80,music:32,sound:true,motion:true,wobble:true})
  const original=await save()
  await tap(272,62)
  await contact('touchStart',255,panel.effects)
  for(const x of [212,158,117,45]) await contact('touchMove',x,panel.effects)
  await contact('touchEnd')
  assert.equal((await save()).effects,0,'Touch drag did not mute effects')
  await page.mouse.move(135,panel.music)
  await page.mouse.down()
  await page.mouse.move(311,panel.music,{steps:9})
  await page.mouse.up()
  await wait(140)
  assert.equal((await save()).music,100,'Mouse drag did not raise music')
  await page.keyboard.press('Home')
  await wait(150)
  assert.equal((await save()).music,0)
  await tap(307,panel.size)
  await tap(263,panel.wobble)
  const edited=await save()
  assert.equal(edited.gui_size,115)
  assert.deepEqual(edited.card,original.card)
  const zoomed=await picture('settings-max')
  assert(zoomed.paper.equals(originalPaper),'Interface size changed the print spacing')
  await page.setViewportSize({width:812,height:375})
  await wait(490)
  await picture('wide-settings')
  await page.keyboard.press('Escape')
  await wait(400)
  const spread=await picture('wide-die')
  assert(spread.count(65,90,282,250,'yellow')>12000,'Die missing from left column')
  assert(spread.count(430,283,165,71,'red')>2000,'No Roll in right column')
  await page.setViewportSize({width:360,height:800})
  await open()
  assert.deepEqual(await save(),edited,'Lost settings on reload')
  const frozen=await picture('wobble-off')
  assert(frozen.count(48,325,260,238,'yellow')>9500,'Existing run did not resume')
  await wait(330)
  const still=await page.screenshot({scale:'css'})
  assert(still.equals(await fs.readFile(path.join(proof,'wobble-off.png'))),'Wobble off left moving ink')

  // An in-progress game must survive both a practice throw and a pretend payout.
  await tap(319,60)
  await tap(76,587)
  await tap(181,422,1620)
  await tap(108,720,1600)
  await tap(254,720,930)
  const practice=await picture('practice-cashed')
  assert(practice.count(46,325,268,210,'blue')>6000,'No sample cash out')
  await tap(180,720,840)
  await tap(180,317,760)
  await tap(100,641,750)
  await tap(180,723,720)
  assert.deepEqual(await save(),edited,'Practice changed a real ticket or wallet')

  await tap(264,54)
  await tap(48,panel.size)
  await tap(265,panel.halftone)
  assert.equal((await save()).gui_size,80)
  await tap(111,panel.actions)
  await picture('ask-reset')
  const before=await save()
  await tap(103,panel.confirm)
  assert.deepEqual(await save(),before,'Cancel cleared progress')
  await tap(111,panel.actions)
  await tap(247,panel.confirm,1030)
  const reset=await save()
  assert.deepEqual([reset.points,reset.bucks,reset.tickets,reset.earned,reset.best,reset.peak,
    reset.perfects,reset.busts,reset.cashouts,reset.card],[0,0,3,0,0,0,0,0,0,{}])
  assert(!reset.seen_help && !reset.wobble && !reset.halftone && reset.motion && reset.gui_size===80)
  assert.deepEqual(await page.evaluate(k=>JSON.parse(localStorage.getItem(k+'.previous')),key),reset,'Old wallet left in backup')
  const help=await picture('reset-guide')
  assert(help.count(35,300,290,255,'yellow')>6400,'Reset did not start practice')
  await tap(295,67)
  await open()
  const title=await picture('size-min')
  assert(title.count(22,610,300,80,'red')>5500,'Intro reopened after dismissal')
  assert.equal((await save()).seen_help,true)
  assert.equal((await save()).halftone,false)
  assert(await page.locator('#paper').evaluate(n=>n.style.display==='none'),'Loader ignored flat colors')
  console.log('Print registration, flat colors, sliders, reflow, keyboard, persistence, reset and intro passed')
}

async function checkWalletUpgrade(){
  const preview='dont-cash-out.preview.wallet.v1'
  const original={...await save(),sound:true,gui_size:100,card:card(2),tickets:7,bucks:34,peak:34}
  delete original.dark // The 1.0 schema predates dark mode.
  const experiment={...original,tickets:9,bucks:122,peak:122,card:card(18),dark:true}
  for(const source of ['original','backup','preview']){
    await page.evaluate(([key,preview,original,experiment,source])=>{
      localStorage.removeItem(key)
      localStorage.removeItem(key+'.previous')
      localStorage.setItem(preview,JSON.stringify(experiment))
      if(source!=='preview')
        localStorage.setItem(key+(source==='backup'?'.previous':''),JSON.stringify(original))
    },[key,preview,original,experiment,source])
    await open()
    await tap(41,43,850) // Leave the resumed run without rolling or spending.
    await tap(41,43) // Mute to trigger a new save through the game.
    const record=await save()
    const expected=source==='preview'?experiment:original
    assert.equal(record?.sound,false,source+' failed to save after resuming')
    assert.equal(record.tickets,expected.tickets)
    assert.equal(record.bucks,expected.bucks)
    assert.equal(record.dark,!!expected.dark)
    assert.deepEqual(record.card,expected.card)
    assert.deepEqual(await page.evaluate(k=>JSON.parse(localStorage.getItem(k)),preview),experiment)
  }
  console.log('1.0 wallet, backup priority, open legacy target and preview-only upgrade passed')
}

// A missing 3D layer still leaves a working score, shadow and buttons.
// Check only the die's area, before and after the first practice roll.
async function checkMobileDice(){
  for(const profile of ['Pixel 7','iPhone 13']){
    page=await browser.newPage({...phone,userAgent:devices[profile].userAgent})
    page.on('pageerror',e=>issues.push(e.message.slice(0,230)))
    page.on('console',m=>{if(m.type()==='error')issues.push(m.text().slice(0,230))})
    await open()
    for(const [state,x,y] of [['idle',183,440],['landed',102,735]]){
      await tap(x,y,1800)
      const frame=await picture(profile.replace(' ','-')+'-'+state)
      assert(frame.count(65,353,230,207,'yellow')>9000,profile+' missing '+state+' die')
      assert(frame.count(65,353,230,207,'ink')>2200,profile+' missing '+state+' ink')
    }
    await page.close()
  }
  console.log('Chromium with Android and iPhone user agents rendered idle and landed dice')
}

async function run(){
  await fs.mkdir(proof,{recursive:true})
  browser=await chromium.launch({channel:'chromium',headless:true,args:['--enable-gpu','--enable-unsafe-swiftshader']})
  page=await browser.newPage(phone)
  cdp=await page.context().newCDPSession(page)
  page.on('pageerror',e=>issues.push(e.message.slice(0,230)))
  page.on('console',m=>{if(m.type()==='error')issues.push(m.text().slice(0,230))})
  const originalPaper=await firstRun()
  await highTarget()
  if(!offline) {
    await shop()
    await states()
  }
  await preferences(originalPaper)
  if(!offline) {
    await checkWalletUpgrade()
    await checkMobileDice()
  }
  assert.deepEqual(issues,[],'Browser errors: '+issues.join('\n'))
  console.log('Passed:',url)
}
run().catch(async error=>{
  console.error(error,issues)
  if(page && !page.isClosed())await picture('failure').catch(()=>{})
  process.exitCode=1
}).finally(async()=>{if(browser)await browser.close()})
