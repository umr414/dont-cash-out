// Lettering is baked into the printed plates. Numeric labels stay live in Godot.
const {GlobalFonts,convertSVGTextToPath,Path2D} = require('@napi-rs/canvas')
const path = require('node:path')
const {p,g,K,join}=require('./press.cjs')
const faces = {headline:'LilitaOne-Regular.ttf', stamp:'BarlowCondensed-Black.ttf', heavy:'ArchivoBlack-Regular.ttf'}
for(const [alias, file] of Object.entries(faces)){
  if(!GlobalFonts.registerFromPath(path.resolve(__dirname,'../../art/fonts',file),alias)) throw new Error(file)
}

const glyphs=new Map()
function outlines(text,face) {
  const id=face+'-'+text
  if(!glyphs.has(id)){
    const svg='<svg xmlns="http://www.w3.org/2000/svg" width="3000" height="200"><text x="0" y="110" font-family="'+face+'" font-size="100">'+text+'</text></svg>'
    const shapes=Array.from(convertSVGTextToPath(Buffer.from(svg)).toString().matchAll(/<path transform="translate\(([-.0-9]+) ([-.0-9]+)\)" d="([^"]+)"/g))
    if(shapes.length!==text.replace(/ /g,'').length) throw new Error('Missing letters in '+text)
    const ink=shapes.map(([,x,y,d])=>new Path2D(d).transform({a:1,b:0,c:0,d:1,e:+x,f:+y}).toSVGString()).join('')
    const [left,top,right,bottom]=new Path2D(ink).computeTightBounds()
    glyphs.set(id,{ink,left,top,width:right-left,height:bottom-top})
  }
  return glyphs.get(id)
}
function type(text,x,y,w,h,fill=K,face='headline',stroke=0){
  const {ink,left,top,width,height}=outlines(text,face)
  return g('translate('+x+' '+y+') scale('+(w/width)+' '+(h/height)+') translate('+(-left)+' '+(-top)+')',
    p(ink,fill,stroke,fill))
}
// The hand-set headline has its own baseline, rotations, spacing and overshoot.
function headline(text,settings,cel){
  return join(Array.from(text,(letter,i)=>{
    const [x,y,w,h,angle]=settings[i]
    const shift=[0,.32,-.42][(cel+i)%3]
    return g('translate('+x+' '+(y+shift)+') rotate('+(angle+shift*.35)+' '+w/2+' '+h/2+')',
      type(letter,0,0,w,h))
  }))
}
module.exports={type,headline,outlines}
