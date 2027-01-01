// Run after web.ps1. The first download loses its connection after headers
// and some WASM have arrived. A retry must start the real game from scratch.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const http = require('node:http')
const path = require('node:path')
const {chromium} = require('playwright')

const files = path.resolve(__dirname, '../builds/web')
const mime = {'.wasm':'application/wasm', '.js':'application/javascript',
  '.html':'text/html', '.png':'image/png'}
let interrupted = false
const server = http.createServer((req, res) => {
  const name = req.url === '/' ? 'index.html' : req.url.slice(1)
  const file = path.join(files, name)
  if (!/^(index[.][a-z.]+|wordmark[.]png)$/.test(name) || !fs.existsSync(file)) {
    res.writeHead(404).end()
    return
  }
  res.writeHead(200, {'Content-Type': mime[path.extname(file)] || 'application/octet-stream',
    'Content-Length': fs.statSync(file).size, 'Cache-Control': 'no-store'})
  if (name === 'index.wasm' && !interrupted) {
    interrupted = true
    fs.createReadStream(file, {end: 65535}).pipe(res, {end: false})
    setTimeout(() => res.destroy(), 500)
  } else fs.createReadStream(file).pipe(res)
})

async function check() {
  const browser = await chromium.launch({channel:'chromium', args:['--enable-unsafe-swiftshader']})
  try {
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
    const page = await browser.newPage({viewport:{width:360, height:800}})
    await page.goto('http://127.0.0.1:' + server.address().port)
    await page.locator('#retry').waitFor({state:'visible', timeout:12000})
    assert(interrupted)
    assert.match(await page.innerText('#notice'), /connection/i)
    await page.click('#retry')
    await page.locator('#load').waitFor({state:'hidden', timeout:60000})
    assert(await page.isVisible('#canvas'))
    console.log('Interrupted download, visible retry and fresh start passed')
  } finally {
    await browser.close()
    server.close()
  }
}

check().catch(error => { console.error(error); process.exitCode = 1 })
