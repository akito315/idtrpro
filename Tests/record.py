"""Offline replay from a fixed simulation seed. No edits to the packaged files."""
from pathlib import Path
import shutil,subprocess,base64,tempfile
from playwright.sync_api import sync_playwright
root=Path(__file__).resolve().parents[1]
temp=tempfile.TemporaryDirectory()
work=Path(temp.name)
traffic=work/'Traffic'
shutil.copytree(root/'Shared',work/'Shared')
shutil.copytree(root/'Traffic'/'src',traffic/'src')
shutil.copy(root/'Traffic'/'build.mjs',traffic)
(traffic/'node_modules').symlink_to(root/'Traffic'/'node_modules',target_is_directory=True)
src=traffic/'src'/'traffic.mjs'
src.write_text(src.read_text().replace('export function create(random=Math.random)',"""let rngSeed=37
export function create(random=()=>((rngSeed=Math.imul(1664525,rngSeed)+1013904223)>>>0)/2**32)"""))
subprocess.run(['node','build.mjs'],check=True,cwd=traffic)
original=(root/'Game'/'dist'/'index.html').read_text()
old=base64.b64encode((root/'Traffic'/'dist'/'index.html').read_bytes()).decode()
new=base64.b64encode((traffic/'dist'/'index.html').read_bytes()).decode()
assert old in original
replay=original.replace(old,new)
with sync_playwright() as p:
 browser=p.chromium.launch(executable_path=shutil.which('chromium'),args=['--enable-unsafe-swiftshader'])
 page=browser.new_page(viewport=dict(width=960,height=540))
 page.on('pageerror',lambda e:print(str(e)[:800],flush=True))
 page.route('**/*',lambda r:r.fulfill(content_type='text/html',body=replay) if r.request.url.endswith('game.html') else r.abort())
 page.add_init_script("""{
 let t=0,q=[];
 window.requestAnimationFrame=f=>q.push(f);
 performance.now=()=>t;
 window.tick=()=>{t+=50;const fs=q.splice(0);for(const f of fs)f(t)}
 }""")
 def frame(count=1):
  data=page.screenshot(type='jpeg',quality=94,timeout=60000)
  for i in range(count):
   (work/f'{frame.n:04d}.jpg').write_bytes(data);frame.n+=1
 frame.n=0
 page.goto('http://localhost:3000/game.html')
 page.wait_for_function("document.getElementById('loading').hidden",polling=100)
 frame(22)
 page.keyboard.press('b')
 page.wait_for_function("!!document.querySelector('#survival')",polling=100)
 child=page.frames[1]
 child.wait_for_function("document.getElementById('go') && !document.getElementById('go').disabled",polling=100)
 frame(25)
 page.keyboard.down('w')
 for i in range(120):
  if i in [4,51,92]:page.keyboard.press('Space')
  if i==19:page.keyboard.down('a')
  if i==22:page.keyboard.up('a')
  if i==25:page.keyboard.up('w')
  if i==37:page.keyboard.down('d')
  if i==40:page.keyboard.up('d')
  if i==56:page.keyboard.down('w')
  child.evaluate('tick()')
  frame()
  if i%20==0:print(i,child.locator('#clock').text_content(),child.locator('#points').text_content(),flush=True)
 print('finish',child.locator('#points').text_content(),flush=True)
 page.keyboard.up('w');page.keyboard.press('b')
 page.wait_for_function("!document.querySelector('#survival')",polling=100)
 page.evaluate("tick()");frame(23)
 browser.close()
subprocess.run(['ffmpeg','-loglevel','error','-framerate','20','-i',str(work/'%04d.jpg'),'-c:v','libx264','-threads','4','-pix_fmt','yuv420p','-crf','15','-movflags','+faststart','-y',str(root.parent/'India-Travel-Simulator-Preview.mp4')],check=True)
