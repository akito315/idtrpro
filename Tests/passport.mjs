import assert from 'node:assert/strict'
import {readFile} from 'node:fs/promises'
const source=(await readFile(new URL('../Game/src/passport.js',import.meta.url),'utf8')).replace('./atlas.mjs',new URL('../Game/src/atlas.mjs',import.meta.url).href)
const {passport}=await import('data:text/javascript,'+encodeURIComponent(source))
const cache={}
globalThis.localStorage={getItem:k=>cache[k],setItem:(k,v)=>cache[k]=v}
const dom={}
const $=name=>dom[name]??={dataset:{},firstElementChild:{style:{}},lastElementChild:{}}
const street=(x,y)=>({x,y}),player=street(0,36)
const distance=(p,q)=>Math.hypot(p.x-q.x,p.y-q.y)
const kiosks=[{visible:true,position:street(-6,27)}]
const config={$,player,street,distance,kiosks,message:()=>{}}
const a=passport(config)
a.tea()
a.tick(1,false)
a.stats()
assert($('book').innerHTML.includes('₹0')&&$('book').innerHTML.includes('11%'))
for(const target of a.locations){Object.assign(player,target);a.tick(.25,true)}
a.tick(15,true)
assert(!a.canRun())
Object.assign(player,kiosks[0].position)
a.impact(25);a.show(true)
assert($('stat0').dataset.v<100&&!$('chai').hidden)
a.tea();a.tick(.1,false);a.show(true)
assert(a.canRun()&&$('stat0').dataset.v===100)
a.result({time:38,longest:38,best:660,score:660})
a.stats()
assert($('book').innerHTML.includes('100%')&&$('book').innerHTML.includes('67%'))
a.result({time:73,longest:73,best:660,score:0})
const b=passport(config);b.stats()
assert($('book').innerHTML.includes('₹15')&&$('book').innerHTML.match(/100%/g).length===2)
console.log('Nine stamps, fatigue, damage, tea purchase, awards across runs and save reload passed')
