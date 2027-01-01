// Run under Node 22+ with the local Worker active. No browser or remote account required.
const assert = require('node:assert/strict')
const {randomBytes} = require('node:crypto')
const root = process.argv[2] || 'ws://127.0.0.1:8797'
const alphabet='23456789ABCDEFGHJKLMNPQRSTUVWXYZ'
const code = () => Array.from(randomBytes(7),v=>alphabet[v%32]).join('')
const sockets=[]
const sleep=t=>new Promise(resolve=>setTimeout(resolve,t))
function seat(room,id) {
  const s=new WebSocket(root+'/v4/'+room+'/'+id)
  const events = []
  s.addEventListener('message',e=>events.push(e.data))
  s.addEventListener('close',e=>events.push('closed'))
  s.addEventListener('error',e=>events.push('error'))
  s.take=async expected=>{
    for(let n=0;!events.length && n<220;n++)await sleep(25)
    const item=events.shift()
    if (expected) assert.equal(item,expected,'Expected '+expected+' on seat '+id+' but received '+item)
    return item
  }
  s.events = events
  sockets.push(s)
  return s
}
async function check(){
  const a=code(),b=code()
  await seat(a,2).take('!error:missing')
  const host=seat(a,1)
  await host.take('!ready')
  const second=seat(b,1)
  await second.take('!ready')
  await seat(a,1).take('!error:busy')
  const x=seat(a,101),y=seat(a,102),z=seat(a,103)
  await Promise.all([x,y,z].map(s=>s.take('!ready')))
  assert.deepEqual((await Promise.all([host.take(),host.take(),host.take()])).sort(),['!arrival:101','!arrival:102','!arrival:103'])
  await seat(a,104).take('!error:full')
  x.send('1:{"kind":"spin"}')
  await host.take('101:{"kind":"spin"}')
  host.send('103:{"kind":"show","line":"🎲"}')
  await z.take('1:{"kind":"show","line":"🎲"}')
  assert.deepEqual(second.events,[])
  assert.deepEqual(y.events,[])
  y.send('103:{"kind":"bye"}')
  await y.take('closed')
  await host.take('!left:102')
  assert.deepEqual(z.events,[])
  const replacement=seat(a,104)
  await replacement.take('!ready')
  await host.take('!arrival:104')
  host.send('!drop:104')
  await replacement.take('!left:1')
  replacement.close()
  await host.take('!left:104')
  host.send('!seal')
  host.send('101:{"kind":"start"}')
  await x.take('1:{"kind":"start"}')
  await seat(a,105).take('!error:started')
  z.send('1:{"kind":"bad","text":"'+'a'.repeat(4100)+'"}')
  await z.take('closed')
  await host.take('!left:103')
  host.close()
  await x.take('!left:1')
  x.close()
  const fresh=seat(a,1)
  await fresh.take('!ready')
  const joined=seat(a,900)
  await joined.take('!ready')
  await fresh.take('!arrival:900')
  joined.close()
  await fresh.take('!left:900')
  assert.deepEqual(second.events,[])
  console.log('Rooms isolated. Four seats, capacity, directed delivery, seat identity, invalid routes, size limits, sealing, teardown and reuse passed.')
}
check().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>sockets.forEach(ws=>ws.close()))
