const {K,I,C,R,Y,N,join,g,p,line,e,box,dots,clip,plate,strip}=require('./press.cjs')
const {type,headline}=require('./type.cjs')

// Red ink extends slightly beyond the keyline like a second pass on a press.
const borders=[
  'M45 23 L77 25 Q139 11 231 12 L226 20 L292 14 L277 39 L307 48 L284 70 L299 89 L282 94 L288 120 L250 118 L245 133 Q170 118 96 129 L43 141 L49 122 L23 125 L36 93 L13 82 L35 62 L19 44 L48 41Z',
  'M44 23 L77 25 Q138 10 232 13 L226 21 L292 14 L278 39 L307 49 L284 69 L300 89 L282 93 L288 119 L249 118 L246 133 Q170 119 97 129 L42 140 L50 122 L23 126 L35 93 L14 81 L35 61 L19 43 L47 40Z',
  'M46 22 L77 24 Q138 12 230 12 L226 20 L293 15 L277 40 L306 49 L284 70 L299 90 L281 94 L289 120 L250 119 L244 133 Q170 117 97 128 L44 140 L49 122 L23 124 L36 93 L13 82 L36 62 L20 44 L48 40Z'
]
const first=[[76,34,38,39,-6],[117,30,39,40,-2],[159,29,38,39,-1],[201,28,10,17,3],[214,27,34,39,2]]
const second=[[51,80,27,35,-7],[79,77,30,35,-4],[110,75,25,35,-3],[138,74,29,35,-1],[178,73,31,36,-1],[211,73,28,36,1],[241,74,22,36,2],[265,75,11,36,5]]
function rays(cel) {
  return g('translate('+[0,.6,-.2][cel]+' 0)',
    p('M0 58 Q0 54 4 54 L20 63 Q23 67 19 68 L2 63Z M2 94 L21 91 Q25 93 21 96 L4 101 Q1 100 2 94 M11 117 Q8 114 12 111 L22 103 Q26 102 26 106 L16 119Z'),
    p('M298 40 L309 26 Q313 24 315 31 L301 43 Q298 44 298 40 M303 63 L318 60 Q321 63 318 67 L303 68 Q299 66 303 63 M307 82 L318 88 L315 94 L302 87 Q300 82 307 82'))
}
function logo(i) {
  const shape=borders[i]
  return join(
    rays(i),g('translate(.8 3.3)',p(shape,K,4.1)),
    g('translate(-1.5 -.7)',p(shape,R,4.2,R)),
    p(shape,R,4.1),headline("DON'T",first,i),headline('CASHOUT!',second,i),
    p('M59 51 L67 50 L70 55 L73 60 L64 63 L61 58 Z M252 40 L259 34 L268 46 L261 53 Z',Y,1.9))
}
function banner(text,y,w,h,cel) {
  const shape=[
    'M22 20 L62 19 Q109 10 207 13 L202 19 L244 16 L234 31 L251 40 L236 57 L243 78 L205 76 L209 83 Q136 74 32 88 L37 77 L14 79 L23 61 L8 54 L26 38 Z',
    'M21 19 L62 20 Q110 10 208 12 L202 19 L244 15 L233 31 L251 39 L237 57 L244 78 L205 76 L209 84 Q136 74 32 88 L37 77 L14 79 L23 60 L9 54 L26 39 Z',
    'M23 20 L62 18 Q110 11 206 13 L203 20 L244 16 L235 31 L251 40 L236 58 L242 79 L205 76 L208 82 Q136 73 32 87 L37 78 L14 78 L23 61 L8 55 L26 38 Z'
  ][cel]
  return join(g('translate(.5 3)',p(shape,K,3.6)),g('translate(-1 -1)',p(shape,R,4,R)),
    p(shape,R,3.5),g('rotate(-2 130 48)',type(text,130-w/2,y,w,h)))
}
async function build() {
  await plate('art/icons/wordmark.png',320,152,logo(0),960)
  await strip('logo',320,152,960,logo)
  for(const [key,text,w,h] of [['shop','SHOP',133,42],['inventory','INVENTORY',184,31],['rules','HOW TO PLAY',187,29],['settings','SETTINGS',175,34]])
    await strip(key,260,98,780,i=>banner(text,47-h/2,w,h,i))
}
module.exports={build,logo}
