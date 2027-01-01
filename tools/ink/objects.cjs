const {K,I,C,R,Y,N,join,g,p,line,e,box,dots,clip,plate,strip}=require('./press.cjs')
const {type}=require('./type.cjs')
const offset=[0,1,-1]

function gleam(x,y,s,fill=Y,cel=0) {
  const d=[
    'M0 -16 Q2 -2 12 0 Q2 1 0 16 Q-2 2 -12 0 Q-1 -2 0 -16 Z',
    'M1 -15 Q3 -2 13 1 Q2 1 0 16 Q-2 3 -12 0 Q-2 -2 1 -15 Z',
    'M0 -17 Q2 -3 12 0 Q1 2 -1 15 Q-2 2 -13 -1 Q-1 -3 0 -17 Z'
  ][cel]
  return g('translate('+x+' '+y+') scale('+s+')',p(d,fill,2.2))
}
function star(x,y,s,fill=K,stroke=0) {
  return g('translate('+x+' '+y+') scale('+s+')',
    p('M0 -15 L4.4 -5 L15 -4 L7 3 L9 14 L0 8 L-10 13 L-8 3 L-15 -5 L-4 -6 Z',fill,stroke))
}
function coin(i=0) {
  const d=offset[i]
  const face=[
    'M-4 -26 C9 -26 19 -15 19 -1 C19 14 9 25 -4 25 C-17 25 -26 13 -26 0 C-26 -15 -17 -26 -4 -26Z',
    'M-3 -26 C10 -26 19 -15 19 0 C19 13 9 26 -4 25 C-18 25 -25 13 -26 -1 C-26 -15 -17 -25 -3 -26Z',
    'M-4 -25 C10 -26 18 -16 19 -1 C19 14 8 25 -4 25 C-17 25 -26 14 -26 1 C-26 -15 -16 -26 -4 -25Z'
  ][i]
  return join(
    p('M-4 -26 L3 -26 C16 -26 26 -15 26 0 C26 14 16 25 4 25 L-5 25 Z',Y,3.4),
    line('M6 -23 L13 -23 M13 -18 L20 -17 M17 -11 L24 -10 M18 -4 L25 -3 M18 4 L25 4 M16 11 L23 11 M12 17 L19 17 M7 22 L14 22',2.2),
    p(face,Y,3.3),
    line('M-21 -4 Q-19 -18 -8 -20 M10 6 Q9 13 2 17',1.85),
    g('rotate('+d+')',type('$',-13,-16,18,31,K,'heavy')))
}
function stubShape(w,h,cel=0){
  const f=offset[cel]
  const half=h*.5
  return 'M13 1 Q'+(w*.45)+' '+f+' '+(w-13)+' 1 Q'+(w-12)+' 13 '+w+' 13 L'+w+' '+(half-12)+' C'+(w-15)+' '+(half-11)+' '+(w-16)+' '+(half+11)+' '+w+' '+(half+12)+' L'+(w+f*.4)+' '+(h-13)+' Q'+(w-12)+' '+(h-12)+' '+(w-13)+' '+h+' Q'+(w*.56)+' '+(h+f)+' 13 '+h+' Q13 '+(h-12)+' 0 '+(h-13)+' L0 '+(half+12)+' C16 '+(half+11)+' 16 '+(half-12)+' 0 '+(half-12)+' L'+(f*.5)+' 13 Q12 12 13 1Z'
}
function perforation(x,y,h,thickness,ink=K) {
  let s=''
  for(let i=y;i<y+h-2;i+=9) s+='M'+x+' '+i+'l.2 4'
  return line(s,thickness,ink)
}
function stub(i=0,fill=C) {
  const d=stubShape(143,78,i)
  return join(
    g('translate(1.2 3)',p(d,K,3.5)),g('translate(-1 -1.4)',p(d,fill,3.8,fill)),p(d,fill,3.5),
    perforation(24,5,72,2),perforation(119,4,73,2),
    box(30,8,83,62,N,2.3,4),
    // The serial bars and star recur on all the tickets.
    star(71,38,1.59,Y,1.9),
    line('M39 31 L45 34 M38 41 L44 41 M40 51 L46 48 M100 31 L94 34 M102 41 L96 41 M101 51 L95 48',2.5),
    line('M14 17 l4 0 M13 21 l5 0 M14 25 l4 0 M125 54 l5 0 M124 58 l7 0 M125 63 l5 0',1.8))
}
function screenShadow(x,y,w,h,id,small=false){
  const r=small?1.07:1.46
  return clip(id,e(x,y,w/2,h/2),dots(x-w/2,y-h/2,w,h,K,r,small?5.8:7))
}
// Three separate pen passes, with the same corner anchors, face axes and pip count.
const outlines=[
  'M-74 -34 Q-74 -45 -64 -51 L-30 -76 Q-24 -81 -12 -80 L58 -68 Q71 -66 72 -55 L76 22 Q76 35 69 41 L32 74 Q24 80 11 77 L-56 64 Q-68 61 -69 50Z',
  'M-73 -35 Q-74 -45 -64 -52 L-29 -76 Q-24 -81 -12 -79 L58 -68 Q71 -65 73 -55 L76 22 Q77 34 68 41 L32 74 Q25 81 11 77 L-55 64 Q-68 61 -69 50Z',
  'M-74 -34 Q-73 -46 -63 -51 L-30 -75 Q-24 -82 -13 -80 L59 -68 Q72 -66 72 -54 L77 21 Q77 35 69 41 L32 73 Q24 80 12 78 L-57 64 Q-69 61 -69 49Z'
]
function drawnDie(i) {
  const d=offset[i]
  const seams=[
    'M-68 -43 Q-45 -40 12 -31 Q21 -29 21 -21 Q23 9 24 71 M20 -29 Q44 -47 66 -61',
    'M-68 -43 Q-44 -40 12 -30 Q22 -29 21 -21 Q23 10 24 72 M20 -28 Q44 -48 66 -61',
    'M-68 -42 Q-46 -40 11 -31 Q21 -29 21 -21 Q22 9 24 71 M20 -29 Q43 -47 66 -60'
  ][i]
  const shape=outlines[i]
  return join(
    g('translate(-1.6 .8)',p(shape,Y,5.1,Y)),p(shape,Y,5.1),
    clip('side'+i,p('M24 -26 L69 -56 L73 32 L27 72Z'),dots(23,-60,51,131,K,1.36,6.9)),
    line(seams,3.8),p('M12 -31 Q20 -31 27 -35 Q21 -27 22 -18 Q19 -28 12 -31Z',K,1.2),
    g('matrix(1 .16 -.96 .76 -1 -55)',e(0,0,13+d*.3,10.4)),
    // One on top, three facing the reader and two on the right.
    g('matrix(1 .17 .05 1 -24 16)',e(-24,-24,9.45,9.8+d*.2),e(-.2,d*.2,10,10.3),e(24,24,9.3+d*.4,10.5)),
    g('matrix(.56 -.43 .045 1 49 7)',e(19+d*.4,-22,10.8,10.1),e(-18,23,10.9,10.2+d*.3)),
    p('M-69 -17 L-67 23 L-64 33 L-65 10Z',K),p('M-25 -74 L-14 -76 L12 -71Z',K))
}
function hero(i){
  const f=offset[i]
  return join(
    screenShadow(164,195,176,27,'ground'+i),
    screenShadow(265,194,71,13,'bank'+i,true),
    g('translate(156 67) rotate('+(-21+f*.23)+') scale(.98)',stub(i)),
    g('translate(52 105) rotate('+(-31+f*2)+') scale(.70)',coin(i)),
    line(['M28 131 Q20 126 17 118 M29 139 L23 135 M82 59 L72 41 M90 50 L86 37',
      'M27 132 Q18 123 16 118 M28 140 L22 135 M81 60 L71 40 M89 49 L86 36',
      'M27 131 Q18 124 16 117 M27 138 L22 135 M82 59 L73 41 M90 50 L87 37'][i],3.1),
    g('translate(148 '+(112+f*.7)+') rotate(-16) scale(1.008)',drawnDie(i)),
    g('translate(254 163) rotate('+(23+f*.65)+') scale(1.08)',coin(i)),
    gleam(46,48,.95,Y,i),gleam(296,127,.70,R,i),gleam(72,170,.77,I,i),
    star(200,13,.55,R,2.9),
    p('M34 162 L38 152 L44 157 L42 164Z M268 8 L273 6 L278 15 L274 17 Z M306 98 L315 93 L317 100 L310 104Z',R,2),
    g('rotate('+f*1.5+' 249 27)',line('M219 24 l7 -13 M229 27 l14 -14 M240 30 l10 -4',3.5)))
}
async function build() {
  await strip('cover',320,224,960,hero)
  await strip('ticketstack',220,112,660,i=>join(
    screenShadow(100,98,138,21,'stack'+i,true),
    g('translate(29 32) rotate(-5) scale(.91)',stub(i,R)),
    g('translate(25 15) rotate(5) scale(.91)',stub(i,C)),
    g('translate(164 74) rotate(17) scale(.99)',coin(i)),
    gleam(186,22,.76,Y,i),gleam(14,86,.47,R,i)))
  // Use one drawing for the legacy, adaptive, themed and splash icons.
  // Keep the ink inside Android's central 66-unit circle on the 108-unit grid.
  const die=g('translate(54 54) rotate(-13) scale(.313)',drawnDie(0))
  const red=box(0,0,108,108,R)
  const themed=join('<defs><mask id="ink" maskUnits="userSpaceOnUse" x="0" y="0" width="108" height="108">',
    die.replaceAll(Y,'#ffffff'),'</mask></defs><g mask="url(#ink)">',box(0,0,108,108,'#ffffff'),'</g>')
  await plate('art/icons/app.png',108,108,join(red,die),864)
  for (const size of [192,512]) await plate('platform/web/app-'+size+'.png',108,108,join(red,die),size)
  await plate('platform/launcher/foreground.png',108,108,die,864)
  await plate('platform/launcher/background.png',108,108,red,432)
  await plate('platform/launcher/monochrome.png',108,108,themed,864)
}
module.exports={coin,stub,star,gleam,drawnDie,stubShape,perforation,screenShadow,build}
