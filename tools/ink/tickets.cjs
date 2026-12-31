const {K,I,C,R,Y,N,join,g,p,line,e,box,dots,clip,plate,strip}=require('./press.cjs')
const {type}=require('./type.cjs')
const {stubShape,star,perforation,screenShadow,coin}=require('./objects.cjs')

function barcode(x,y,h) {
  let pos=0
  const bars=[2,1,1,3,1,2,4,1,2,1,2,1,2,3,1,3,2,3,1,1,2,1,1,4,1,3]
  return g('translate('+x+' '+y+')',bars.map((b,i)=>{
    const mark=box(pos,0,b,h-(i%5===1?2:0),K)
    pos+=b+1+(i%4===1?1:0)
    return mark
  }))
}

function card(i) {
  const d=stubShape(298,239,i)
  return g('translate(5 4)',
    g('translate(2 5)',p(d,K,3.7)),g('translate(-1.5 -.5)',p(d,Y,4,Y)),p(d,Y,3.6),
    clip('pat'+i,p(d),g('rotate(-23 149 100)',
      dots(-27,-80,90,179,K,1.04,6.4),dots(227,104,104,160,K,1.04,6.4))),
    line('M9 19 Q18 17 20 9 M277 10 Q279 18 288 19 M10 219 Q18 220 20 231 M288 219 Q279 220 277 230',2.2),
    g('translate(0 '+[0,.3,-.35][i]+')',type('YOUR TARGET',63,21,172,26),
      star(44,34,.76),star(253,34,.76)),
    box(32.5,59,233,119,K,0,9),box(36,62.5,226,112,I,0,6),
    g('translate(12 193) rotate(-90)',perforation(0,0,276,2.0)),
    barcode(31,207,17),type('4 TO 25',194,207,72,17,K,'heavy'),
    e(149,215,4.6))
}
function foil() {
  const diamond='M0 -14 L12 0 L0 14 L-12 0 Z'
  let pattern=''
  for(let row=-2;row<12;row++) for(let col=-2;col<12;col++){
    const x=col*24+(row%2)*12,y=row*14
    pattern+=g('translate('+x+' '+y+')',p(diamond,N,1.45,'#979990'),e(0,0,1.1,1.1,'#94978f'))
  }
  return join(box(0,0,226,112,'#c5c4bc'),pattern,
    g('rotate(-2 113 56)',p('M27 30 L201 30 L195 41 L203 49 L197 83 L24 83 L30 71 L21 62Z','#c5c4bc'),
      type('SCRATCH HERE',33,44,160,25)),
    line('M17 50 L9 57 L17 64 M209 48 L217 55 L209 62',3.1))
}
function speckles(i,width,height) {
  let seed=1621
  function random(){seed=(seed*48271)%2147483647;return seed/2147483647}
  const shapes=[]
  for(let j=0;j<450;j++){
    const r=.14+random()**2*.86
    shapes.push(e(random()*width,random()*height,r*1.38,r*.75,'#000'))
  }
  return join(shapes)
}
function receipt(i,key,text,paper,stamp) {
  const d=stubShape(278,128,i)
  const id=key+'ink'+i
  const texture='<defs><mask id="'+id+'" maskUnits="userSpaceOnUse" x="0" y="0" width="208" height="86">'+box(0,0,208,86,'#fff')+speckles(i,208,86)+'</mask></defs>'
  const imprint=join('<rect x="5" y="6" width="197" height="74" rx="9" fill="none" stroke="'+stamp+'" stroke-width="5"/>',
    type(text,15,20,177,46,stamp,'stamp'))
  return join(
    screenShadow(162,151,232,31,'shadow'+i),
    g('translate(10 37) rotate(-6 0 0)',
      g('translate(1.7 4.5)',p(d,K,3.5)),g('translate(-1.2 -1)',p(d,paper,4,paper)),p(d,paper,3.5),
      perforation(26,4,122,2.2),perforation(252,5,123,2.2),
      clip('spots'+i,p('M34 8 L125 8 L34 56Z M244 81 L244 121 L162 121Z'),dots(30,5,229,120,K,.96,6.4)),
      g('translate(35 '+(22+[0,.5,-.5][i])+') rotate(-4 104 43)',texture,
        '<g mask="url(#'+id+')">'+imprint+'</g>')))
}
async function build(){
  await strip('scratch',310,252,930,card)
  await plate('art/icons/foil.png',226,112,foil(),678)
  for(const args of [['perfect','PERFECT',Y,R],['cashed','CASHED OUT',C,K],['bust','BUST',I,R],['grand','1,000 BUCKS',Y,R]])
    await strip(args[0],308,180,924,i=>receipt(i,...args))
}
module.exports={build}
