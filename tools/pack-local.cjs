// Make an optional, self-contained preview of the single-threaded Web export.
// Keep the hosted build and its cacheable assets untouched.
const fs = require('node:fs')
const path = require('node:path')
const { gzipSync } = require('node:zlib')

const source = path.join(__dirname, '..', 'builds', 'web')
const output = path.join(source, '..', 'Dont Cash Out.html')
const read = name => fs.readFileSync(path.join(source, name))
const uri = (contents, type) => 'data:' + type + ';base64,' + contents.toString('base64')

function replaceOnce(input, needle, replacement) {
  if (input.split(needle).length !== 2) throw new Error('Unexpected Web template at ' + needle)
  return input.replace(needle, () => replacement)
}

let html = read('index.html').toString()
let engine = read('index.js').toString()

for (const file of ['wordmark.png', 'index.icon.png', 'index.apple-touch-icon.png']) {
  html = replaceOnce(html, '"' + file + '"', '"' + uri(read(file), 'image/png') + '"')
}

// The Godot 4.8 Web loader has a single resource reader and two audio worklets.
// Only the in-memory copy used by this file receives the local URL substitutions.
for (const suffix of ['.audio.worklet.js', '.audio.position.worklet.js']) {
  const local = uri(read('index' + suffix), 'text/javascript')
  engine = replaceOnce(engine, 'return `' + '${loadPath}' + suffix + '`;', 'return "' + local + '";')
}
engine = replaceOnce(engine, 'return fetch(file).then(function (response)',
  'return window.cashRead(file).then(function (response)')
// A file URL has no service-worker registration. Skip Godot's update probe.
const pwaProbe = 'function _godot_js_pwa_cb(p_update_cb){'
engine = replaceOnce(engine, pwaProbe, pwaProbe + 'if(location.protocol==="file:")return;')

const wasm = uri(gzipSync(read('index.wasm'), {level: 7}), 'application/gzip')
const pack = uri(read('index.pck'), 'application/octet-stream')
const reader = `<script>
    window.cashRead = async file => {
      if (file === 'index.pck') return fetch('${pack}')
      if (file !== 'index.wasm') throw new Error('Missing bundled file ' + file)
      const archive = await fetch('${wasm}')
      const stream = archive.body.pipeThrough(new DecompressionStream('gzip'))
      return new Response(stream, {headers: {'Content-Type':'application/wasm'}})
    }
  </script>
  `
html = replaceOnce(html, '<script src="index.js"', reader + '<script src="' +
  uri(Buffer.from(engine), 'text/javascript') + '"')

const licenses = fs.readdirSync(path.join(source, 'licenses'))
  .filter(name => name.endsWith('.txt')).sort()
  .map(name => name + '\n' + read(path.join('licenses', name))).join('\n\n')
html = replaceOnce(html, '</body>', '<script type="text/plain" id="licenses">\n' +
  licenses.replace(/<\/script/gi, '<\\/script') + '\n</script>\n</body>')
fs.writeFileSync(output, html)
console.log('Wrote', output, '(' + Math.ceil(Buffer.byteLength(html) / 1024) + ' KiB)')
