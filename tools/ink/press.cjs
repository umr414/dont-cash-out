// Studio utilities. These assemble static pen drawings. No noise, rig, or in-game deformation.
const sharp = require('sharp')
const fs = require('node:fs')
const path = require('node:path')
const ROOT = path.resolve(__dirname, '../..')
const K = '#000000', I = '#FEF6DD', C = '#A0C5C6', R = '#E1202D', Y = '#EDD600', N = 'none'

const join = (...parts) => parts.flat(Infinity).join('')
const g = (transform, ...children) => '<g transform="' + transform + '">' + join(children) + '</g>'
const p = (d,fill=K,width=0,stroke=K) =>
  '<path d="'+d+'" fill="'+fill+'"'+ (width ? ' stroke="'+stroke+'" stroke-width="'+width+'"' : '') + '/>'
const line = (d,width=3,stroke=K) => p(d,N,width,stroke)
const e = (x,y,rx,ry=rx,fill=K,sw=0,stroke=K) =>
  '<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+sw+'"/>'
const box = (x,y,w,h,fill,stroke=0,r=0) =>
  '<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" fill="'+fill+'" rx="'+r+'" stroke="'+K+'" stroke-width="'+stroke+'"/>'
// A flat screen, made of opaque dots on transparent paper. No raster noise or gradients.
function dots(x,y,w,h,fill=K,r=1.35,pitch=7) {
  let paths=''
  for(let j=0;j<h;j+=pitch/2) for(let i=(j%pitch?pitch/2:0);i<w;i+=pitch)
    paths+='M'+(x+i-r)+' '+(y+j)+'a'+r+' '+r+' 0 1 0 '+r*2+' 0a'+r+' '+r+' 0 1 0 '+(-r*2)+' 0'
  return p(paths,fill)
}
const clip = (id,mask,...children) => '<defs><clipPath id="'+id+'">'+mask+'</clipPath></defs><g clip-path="url(#'+id+')">'+join(children)+'</g>'
const svg = (w,h,content) => '<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'" stroke-linecap="round" stroke-linejoin="round">'+join(content)+'</svg>'
async function plate(name,w,h,content,size=w,source=false) {
  const data=svg(w,h,content)
  const dest=path.join(ROOT,name)
  fs.mkdirSync(path.dirname(dest),{recursive:true})
  if (source) fs.writeFileSync(dest.replace('.png','.svg'),data)
  await sharp(Buffer.from(data),{density:72*size/w}).resize(size,Math.round(size*h/w)).png({compressionLevel:9}).toFile(dest)
}
async function strip(name,w,h,width,draw,frames=3) {
  const content=Array.from({length:frames},(_,i)=>g('translate('+(i*w)+' 0)',
    clip('bounds'+i,box(0,0,w,h,K),draw(i))))
  await plate('art/cels/'+name+'.png',w*frames,h,content,width*frames)
}
module.exports={K,I,C,R,Y,N,join,g,p,line,e,box,dots,clip,svg,plate,strip}
