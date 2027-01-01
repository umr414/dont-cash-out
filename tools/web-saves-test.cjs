// Standalone Web game integration. Run against an export served locally,
// optionally with --webkit. Use an isolated test profile, never a real wallet.
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const fs = require('node:fs/promises')
const path = require('node:path')
const tempBase = process.env.LOCALAPPDATA || require('node:os').tmpdir()
let url = process.argv[2] || '--local'
const apple = process.argv.includes('--webkit')
const local = url.startsWith('--')
const http = require('node:http')
const content = {html:'text/html',js:'text/javascript',wasm:'application/wasm',png:'image/png',
  webmanifest:'application/manifest+json',ttf:'font/ttf',pck:'application/octet-stream'}
const server = http.createServer(async(req,res)=>{
  const route = new URL(req.url, url).pathname
  const file = route.slice('/dont-cash-out/'.length) || 'index.html'
  if (!route.startsWith('/dont-cash-out/') || !/^[a-z0-9.-]+$/i.test(file) || file.startsWith('.')) return res.writeHead(404).end()
  try {
    const body=await fs.readFile(path.resolve(__dirname,'../builds/web', file))
    res.writeHead(200,{'content-type':content[file.split('.').pop()] || 'application/octet-stream',
        'cache-control':'no-store','content-length':body.length})
    res.end(body)
  } catch {res.writeHead(404).end()}
})
const dest = path.resolve(__dirname,'../builds',apple ? 'review-saves-webkit' : 'review-saves-chromium')
const key = 'dont-cash-out.wallet.v1'
const errors = []
let session, p, profile
const wallet = () => p.evaluate(k=>JSON.parse(localStorage.getItem(k)),key)
const pause = t => p.waitForTimeout(t)
const tap = async(x,y) => {await p.touchscreen.tap(x,y);await pause(760)}
const picture = async n => p.screenshot({path:path.join(dest,n+'.png'),scale:'css'})
const launch = async() => {
  await p.goto(url,{waitUntil:'domcontentloaded',timeout:120000})
  await p.locator('#load').waitFor({state:'hidden',timeout:120000})
  await pause(800)
}
async function saves() {
  await tap(271,53)
  await tap(180,656)
  await p.locator('#cash-saves').waitFor({timeout:8000})
  await p.evaluate(()=>document.fonts.ready)
}
async function run() {
  if (local) {
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
    url='http://127.0.0.1:'+server.address().port+'/dont-cash-out/'
  }
  await fs.mkdir(dest,{recursive:true})
  const engine=apple ? webkit : chromium
  const settings=apple ? {} : {channel:'chromium',args:['--enable-gpu','--enable-unsafe-swiftshader','--disable-renderer-backgrounding']}
  // Keep WebKit's nested disk cache under the Windows path length limit.
  profile=await fs.mkdtemp(path.join(tempBase,'dco-wk-'))
  const openProfile=async offline => {
  session=await engine.launchPersistentContext(profile,{...settings,offline,viewport:{width:360,height:800},isMobile:true,deviceScaleFactor:1,hasTouch:true,
    userAgent:'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'})
  p=session.pages()[0] || await session.newPage()
  p.on('pageerror',e=>errors.push(e.message))
  p.on('console',m=>{if(/SCRIPT ERROR|ERROR:|SHADER ERROR/.test(m.text())) errors.push(m.text().slice(0,280))})
  }
  await openProfile(false)
  await launch()
  assert(await p.locator('link[rel=manifest]').count())
  await tap(297,52)
  const start=await wallet()
  assert(start?.seen_help)
  await saves()
  await picture('phone')
  assert(await p.locator('#open').isHidden())
  assert.match(await p.locator('#install').textContent(),/Add to Home Screen/)
  const service = await p.evaluate(()=>!!navigator.serviceWorker)
  if(service) {
    await p.waitForFunction(()=>document.querySelector('#offline').innerText.includes('ready offline'),null,{timeout:45000})
    await picture('ready')
    console.log('Complete offline cache')
  } else console.log('Engine lacks a service worker')
  if (!apple) {
    const cdp=await session.newCDPSession(p)
    const result=await cdp.send('Page.getInstallabilityErrors')
    assert.deepEqual(result.installabilityErrors,[])
    console.log('Installability checks passed')
  }
  const filePromise=p.waitForEvent('download',{timeout:12000})
  await p.locator('#export').tap()
  const file=await filePromise
  const backup=await fs.readFile(await file.path(),'utf8')
  assert.deepEqual(JSON.parse(backup),start)
  await p.locator('#cash-saves summary').tap()
  await p.locator('#copy').tap()
  const code=await p.locator('#code').inputValue()
  assert.deepEqual(JSON.parse(Buffer.from(code.slice(5),'base64').toString()),start)
  await p.locator('#code').fill('DCO1-InVua25vd24i')
  await p.locator('#read').tap()
  await p.locator('#cash-saves [role=alert]').getByText(/Invalid/).waitFor()
  const fileInput = text => p.locator('#picker').setInputFiles({name:'save.json',mimeType:'application/json',buffer:Buffer.from(text)})
  await fileInput(JSON.stringify({...start,points:-1}))
  await pause(420)
  assert(await p.locator('#restore').isHidden())
  assert.deepEqual(await wallet(),start)
  const run={...start,dark:true,tickets:2,points:21,earned:145,bucks:44,peak:56,best:18,perfects:2,
    busts:4,cashouts:5,card:{target:19,total:9,last:5,rolls:2,outcome:0}}
  await fileInput(JSON.stringify(run))
  await p.locator('#restore').waitFor()
  assert.match(await p.locator('#after').textContent(),/44 bucks.*9\/19/)
  await picture('confirm')
  await p.locator('#cancel').tap()
  assert.deepEqual(await wallet(),start)
  await fileInput(JSON.stringify(run))
  await p.locator('#accept').tap()
  await pause(1300)
  assert.deepEqual(await wallet(),run)
  assert.deepEqual(await p.evaluate(k=>JSON.parse(localStorage.getItem(k+'.previous')),key),start)
  await picture('imported-run')
  console.log('File, code, rejection, explicit confirmation, cancellation and active ticket restore passed')
  if (local && service) {
    await new Promise(resolve=>server.close(resolve))
    console.log('Local server stopped. Testing with no origin server.')
    await launch()
    assert.deepEqual(await wallet(),run)
    console.log('Offline reload passed')
  }
  await session.close()
  await openProfile(service && !local)
  await launch()
  assert.deepEqual(await wallet(),run)
  await picture('reopened')
  await saves()
  await picture('dark')
  await p.setViewportSize({width:812,height:375})
  await pause(650)
  await picture('landscape')
  await p.locator('#cash-saves summary').tap()
  await p.locator('#code').fill(code)
  await p.locator('#read').tap()
  await p.locator('#restore').waitFor()
  await p.locator('#accept').tap()
  await pause(1200)
  assert.deepEqual(await wallet(),start)
  await p.setViewportSize({width:360,height:800})
  await pause(650)
  await saves()
  await p.locator('#close').tap()
  await pause(400)
  await tap(270,656)
  await picture('home')
  assert.deepEqual(await wallet(),start)
  assert.deepEqual(errors,[])
  console.log('Restart, landscape, restore by code, save continuity and return to home passed. Offline launch tested:',service)
}
run().catch(async err=>{
  console.error(err,errors)
  if (p) {
    console.error(await p.locator('body').innerText({timeout:2200}).catch(()=>'(no page)'))
    await picture('failure').catch(()=>{})
  }
  process.exitCode=1
}).finally(async()=>{
  if (server.listening) server.close()
  await session?.close()
  if (!profile) return
  const real=await fs.realpath(profile)
  if (path.dirname(real)===await fs.realpath(tempBase) && /^dco-wk-[a-z0-9]{6}$/i.test(path.basename(real))) {
    await fs.rm(real,{recursive:true,maxRetries:5})
  }
})
