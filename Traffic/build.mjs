import {build} from 'esbuild'
import fs from 'node:fs'
const read=f=>fs.readFileSync(f,'utf8')
let html=read('src/page.html')
const entry={entryPoints:['src/main.js']}
const result=await build({...entry,bundle:true,minify:true,write:false,target:'es2020',legalComments:'none'})
const fonts=[['Title','barlow-condensed','latin','800-italic'],['Stats','barlow','latin','700-normal'],['Sign','teko','latin','700-normal'],['Hindi','teko','devanagari','700-normal']]
let css=fonts.map(([name,font,script,variant])=>{
 const file='node_modules/@fontsource/'+font+'/files/'+font+'-'+script+'-'+variant+'.woff2'
 return '@font-face{font-family:'+name+';src:url(data:font/woff2;base64,'+fs.readFileSync(file).toString('base64')+') format("woff2");}'
}).join('\n')
let license=['three','@fontsource/teko','@fontsource/barlow','@fontsource/barlow-condensed'].map(p=>read('node_modules/'+p+'/LICENSE')).join('\n')
fs.mkdirSync('dist',{recursive:true})
fs.writeFileSync('dist/index.html',html.replace('/*css*/',()=>css+read('src/style.css')).replace('/*app*/',()=>result.outputFiles[0].text.replace(/<\/script/ig,'<\\/script'))+'\n<!--\n'+license+'\n-->')
