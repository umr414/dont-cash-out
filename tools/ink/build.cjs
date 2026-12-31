async function print() {
  for (const plate of ['objects','logo','tickets','icons','finale']) await require('./'+plate+'.cjs').build()
}
print().catch(e=>{console.error(e);process.exitCode=1})
