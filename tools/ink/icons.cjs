const {K,I,C,R,Y,N,join,g,p,line,e,box,dots,clip,plate,strip}=require('./press.cjs')
const {type}=require('./type.cjs')
const {coin,star,stub}=require('./objects.cjs')

function icons() {
  const loud=p('M6 24 Q6 21 9 21 L16 21 L31 8 Q36 4 36 9 L36 55 Q36 60 31 56 L16 43 L9 43 Q6 43 6 39Z')
  return {
    sound:join(loud,line('M43 23 Q52 33 43 42 M50 15 Q66 31 50 49',5.6)),
    silent:join(loud,line('M44 25 L58 40 M58 25 L44 40',5.8)),
    help:join(e(32,32,26,26,I,5.3),type('?',21,14,21,35)),
    settings:join(p('M26 4 L38 4 L40 11 L43 13 L50 10 L58 19 L54 25 L55 28 L61 31 L59 42 L52 42 L49 46 L51 52 L41 59 L36 54 L31 55 L27 61 L16 57 L17 50 L13 46 L7 47 L3 36 L9 32 L9 28 L5 22 L12 13 L19 16 L24 12 Z',I,4.6),
      e(32,32,10.6,10.9,I,5.5)),
    knob:join(e(32,35,27,26),e(32,30,26,26,Y,5.4),e(32,30,7,7)),
    back:join(line('M54 32 Q34 31 9 32 M29 12 L8 32 L29 52',7.7)),
    cash:g('translate(32 32) rotate(10)',coin()),
    point:star(32,31,1.77,Y,2.1),
    ticket:g('translate(2 22) rotate(-12) scale(.393)',stub()),
    shop:join(p('M9 23 L55 23 L55 55 L9 55 Z',I,4.5),
      box(16,34,13,21,K),box(36,35,12,11,C,3),
      p('M4 23 L11 8 Q32 7 53 8 L60 23 Q59 35 46 28 Q38 34 32 28 Q25 34 18 28 Q4 35 4 23Z',R,4.5),
      p('M20 10 L18 27 Q24 32 31 27 L31 10Z M42 10 L46 27 Q52 30 58 26 L52 10Z',I),
      line('M18 27 L20 10 M31 27 L31 10 M46 27 L42 10',2.7)),
    inventory:join(p('M6 20 Q5 15 12 13 L47 5 L51 37 L6 43Z',Y,4.2),
      p('M6 20 Q5 16 13 17 L55 17 Q58 17 58 22 L58 51 Q58 56 53 56 L12 56 Q6 56 6 49Z',I,4.3),
      box(35,28,26,17,R,4.2,5),e(42,36.5,3.2,3.2,I),
      line('M13 25 L21 25 M25 25 L29 25 M13 48 L20 48 M25 48 L29 48',2.5)),
  }
}
async function build() {
  for(const [name,art] of Object.entries(icons()))await plate('art/icons/'+name+'.png',64,64,art,192)
  await plate('art/icons/dots.png',120,95,clip('corner',p('M0 0 L120 0 Q100 22 67 34 Q38 45 20 80 L0 95Z'),
    dots(0,0,120,95,K,1.22,8)),360)
  await plate('art/icons/shadow.png',220,58,clip('shadow',p('M4 32 C6 12 125 -2 184 7 C231 15 228 37 163 46 C123 54 5 65 4 32Z'),
    dots(0,0,220,58,K,1.52,7.2)),660)
}
module.exports={build}
