// Three independently printed words share the same 400-unit page. Only their
// entrances move at runtime. All paths, shadows and line boil are baked here.
const {GlobalFonts,Path2D}=require('@napi-rs/canvas')
const path=require('node:path')
const {K,I,R,Y,join,g,p,line,e,clip,strip}=require('./press.cjs')
const {outlines}=require('./type.cjs')
if (!GlobalFonts.registerFromPath(path.join(__dirname,'Bangers-Regular.ttf'),'finale')) {
  throw new Error('Missing Bangers master for the final lettering')
}

// Position, optical width, cap height, lean and extra red ink per glyph.
// The three baselines rise to the right. The outside contours interlock.
const words=[
  [['D',45,110,76,119,.11,3],['O',123,107,64,116,.105,3.8],
   ['N',191,107,67,111,.085,3.7],['T',296,106,65,112,.14,3]],
  [['C',26,255,77,115,.13,7.3],['R',105,253,67,113,.13,3.2],
   ['A',165,253,65,115,.09,2.8],['S',235,252,60,113,.13,3.3],
   ['H',297,252,67,113,.10,4.3]],
  [['O',52,400,85,135,.12,4],['U',146,398,77,135,.125,4],
   ['T',229,400,70,129,.13,4]]
]
const crops=[55,199,360]

// Displace control points in page space, keeping holes and all shadow
// impressions registered. Static cels cost nothing to generate during play.
function pen(d,cel,seed=0,amount=1){
  const phase=cel*2.0944+seed*2.7
  const change=(x,y)=>[
    x+amount*(.62*Math.sin(y*.073+x*.039+phase)+.33*Math.cos(x*.235-y*.18-phase)),
    y+amount*(.63*Math.cos(x*.053+y*.061+phase)+.31*Math.sin(y*.23+x*.121-phase))]
  return d.replace(/(-?\d+(?:\.\d+)?) (-?\d+(?:\.\d+)?)/g,(_,x,y)=>change(+x,+y).map(v=>v.toFixed(2)).join(' '))
}

function glyph([letter,x,y,w,h,slant,weight],cel,index){
  // Remove the common italic angle before sizing each letter. Restoring
  // an individual lean keeps the counters round on narrow portrait pages.
  const outline=new Path2D(outlines(letter,'finale').ink)
  outline.transform({a:1,b:0,c:.218,d:1,e:0,f:0})
  const [l,t,r,b]=outline.computeTightBounds()
  const a=w/(r-l),d=h/(b-t),c=-slant*d
  const dx=x-a*l-c*t+slant*h*.5,dy=y-d*t
  const lean=.151
  outline.transform({a,b:-lean*a,c,d:d-lean*c,e:dx,f:dy-lean*(dx-200)})
  return {d:pen(outline.toSVGString(),cel,index),weight}
}

function press(forms){
  const black=forms.map(({d,weight})=>p(d,K,weight+8.7))
  const face=forms.map(({d,weight})=>join(p(d,K,weight+8.6),p(d,R,weight,R)))
  return join(g('translate(5.5 11.3)',black),g('translate(3.3 6)',black),black,face)
}

const hits=[
  'M78 109 Q59 91 48 77 M70 114 L35 102 M88 102 L77 75 M361 196 L379 173 M368 206 L386 193',
  'M40 413 L15 411 M39 423 L15 430 M46 433 L24 453',
  'M45 557 L21 569 M49 567 L26 592 M56 575 L46 597 M334 574 L346 594 M347 567 L369 589 M359 557 L381 573'
]
function shout(row,cel){
  const letters=words[row].map((letter,i)=>glyph(letter,cel,i))
  // Bent teardrop apostrophe and a painted star instead of a round stop.
  if(row===0) letters.push({d:pen('M274 114 C269 112 268 106 270 101 Q277 82 293 89 C303 97 292 119 273 134 L268 132 Z',cel,3),weight:1})
  if(row===2) letters.push({d:pen('M317 486 Q319 462 322 434 L329 383 Q342 380 355 378 L377 376 Q373 390 365 409 L336 480 L325 481 L319 489 Z',cel,4),weight:1.7})
  const star=pen('M332 475 L342 495 L365 497 L349 514 L353 537 L332 526 L312 538 L315 514 L300 497 L321 495 Z',cel,2,1.65)
  return g('translate(0 '+(-crops[row])+')',
    line(pen(hits[row],cel,1,1.5),5.6),
    press(letters),
    row===2?join(g('translate(4 6)',p(star,K,6.2)),p(star,Y,5.2)):'')
}

// The paper is deliberately uneven. The broad central strip remains clear
// for names, player-written dares and the list of people taking the dare.
const tear='M7 33 L21 25 L38 22 L49 17 L64 21 L75 16 L94 27 L96 17 L108 11 L114 15 L128 10 L152 9 L166 6 L179 12 L182 18 L198 17 L188 29 L226 23 L237 24 L261 15 L284 12 L301 7 L312 12 L319 9 L325 33 L332 37 L349 33 L346 51 L353 75 L350 94 L354 128 L351 163 L341 171 L329 179 L339 179 L333 190 L342 208 L337 217 L348 226 L342 242 L349 250 L344 271 L348 277 L344 316 L350 338 L347 358 L351 403 L337 399 L325 405 L320 400 L312 413 L291 421 L279 425 L271 420 L261 418 L245 423 L229 430 L220 427 L199 433 L182 432 L159 439 L151 434 L162 423 L141 429 L122 426 L94 434 L79 433 L72 441 L56 443 L42 429 L37 420 L25 421 L9 418 L12 397 L5 359 L10 339 L5 334 L10 320 L6 297 L13 267 L9 226 L13 203 L6 195 L22 181 L7 174 L12 155 L5 151 L10 134 L9 115 L15 95 L11 85 L13 61 L17 47 Z'
function edgePrint(){
  const ink=[]
  for(const [x,y,dir] of [[12,39,1],[346,42,-1],[343,159,-1],[345,220,-1],[12,220,1],[11,390,1],[340,377,-1]]){
    for(let j=-7;j<9;j++)for(let i=0;i<6;i++){
      const weight=1-Math.hypot(i/6,j/9)
      if(weight>.1)ink.push(e(x+dir*(i*5.1+2.1*(j%2)),y+j*5,weight*2+.24))
    }
  }
  return join(ink)
}

// Subdivide long cuts into short, uneven pulls. The big tears stay fixed
// from cel to cel while the fibers at the edge catch the pen differently.
function rip(cel){
  const points=tear.match(/\d+ \d+/g).map(pair=>pair.split(' ').map(Number))
  const edge=points.map(([x,y],i)=>{
    const [a,b]=points[(i+1)%points.length]
    const n=Math.ceil(Math.hypot(a-x,b-y)/4)
    let stroke=x+' '+y
    for(let j=1;j<n;j++){
      const q=Math.sin(i*1.942+j*2.05+cel*.24)
      const px=(x+(a-x)*j/n+q*1.6).toFixed(2)
      const py=(y+(b-y)*j/n+Math.cos(i*2+q*3.8)*1.6).toFixed(2)
      stroke+=' L'+px+' '+py
    }
    return stroke
  })
  return pen('M'+edge.join(' L')+' Z',cel,1,1.3)
}

function paper(cel){
  const cut=rip(cel)
  const marks=pen('M19 404 L42 382 M25 406 L34 396 M318 28 L311 53 M319 43 L316 53 M21 177 L31 175 M337 167 L326 175',cel,2)
  return join(
    p(cut,I,4.8),
    clip('scrap'+cel,p(cut),edgePrint(),line(marks,1.9)),
    line(pen('M40 105 Q146 102 228 104 L318 105 M42 358 Q124 359 215 356 L316 357',cel,0,.87),4.6)
  )
}

async function build(){
  for(let i=0;i<3;i++) await strip('final_'+['dont','crash','out'][i],400,246,1080,c=>shout(i,c))
  await strip('final_paper',360,450,972,paper)
}
module.exports={build,shout,paper,crops}
