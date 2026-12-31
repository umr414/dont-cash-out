// Compare common stopping rules against the optimal expected point return.
// Each ticket is independent. Exact hits pay twice the target. Overshoots pay zero.
const policies = {
  'Stop before risk': (gap) => gap >= 6,
  'Push at 5': (gap) => gap >= 5,
  'Push at 4': (gap) => gap >= 4,
  'Push at 3': (gap) => gap >= 3,
  'Always roll': () => true,
  'Maximize mean': (gap, total, expected) => expected > total
}

function study(goal, policy) {
  const memo = new Map()
  function play(total) {
    if (total > goal) return [0, 0, 0, 1]
    if (total === goal) return [goal * 2, 0, 1, 0]
    if (memo.has(total)) return memo.get(total)
    let next = [0, 1, 0, 0]
    for (let die = 1; die <= 6; die++) {
      const v = play(total + die)
      for (let i = 0; i < 4; i++) next[i] += v[i] / 6
    }
    if (total > 0 && !policy(goal - total, total, next[0])) next = [total,0,0,0]
    memo.set(total, next)
    return next
  }
  return play(0)
}

for (const [name, policy] of Object.entries(policies)) {
  const avg = [0,0,0,0]
  for (let i = 1; i <= 25; i++) study(i, policy).forEach((v,j) => avg[j] += v / 25)
  const [points,rolls,hits,busts] = avg
  const net = points * 2 - 10
  console.log(name.padEnd(18), points.toFixed(2), 'pts,', rolls.toFixed(2),'rolls,',
    (100 * hits).toFixed(1) + '% perfect,', (100 * busts).toFixed(1) + '% bust,',
    net.toFixed(2), 'net bucks per paid ticket')
}
