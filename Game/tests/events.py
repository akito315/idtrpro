"""In-browser validation of journal, mini-game renderers and simulation."""
from playwright.sync_api import sync_playwright
import shutil
with sync_playwright() as api:
 browser=api.chromium.launch(executable_path=shutil.which('chromium'),args=['--enable-unsafe-swiftshader'])
 page=browser.new_page(viewport=dict(width=1280,height=720))
 errors=[]
 def fault(e):
  print(str(e)[:800],flush=True)
  errors.append(str(e)[:800])
 page.on('pageerror',fault)
 page.on('console',lambda m:fault(m.text) if m.type=='error' else None)
 def route(r):
  url=r.request.url.split('/')[-1]
  if url in ['index.html','check.html']:r.fulfill(path='dist/'+url,content_type='text/html')
  else:r.abort()
 page.route('**/*',route)
 page.add_init_script("""window.queueFrame=[];window.requestAnimationFrame=fn=>window.queueFrame.push(fn)
 window.step=(count=1)=>{for(let i=0;i<count;i++){let fs=window.queueFrame.splice(0);window.now=Math.max(performance.now(),window.now||0)+105;for(const f of fs)f(window.now)}}
 """)
 page.goto('http://localhost:3000/check.html')
 page.wait_for_function('window.testResult',polling=100,timeout=65000)
 result=page.evaluate('window.testResult')
 print(result,flush=True)
 page.goto('http://localhost:3000/index.html')
 page.wait_for_function('document.querySelector("#loading").hidden',polling=100,timeout=65000)
 for mode,name in [('火車','Train'),('小食','Food'),('恒河','Swim'),('河上','Jet')]:
  page.keyboard.press('j')
  page.locator('#hub button',has_text=mode).last.click()
  page.evaluate("step()")
  assert not page.locator('#event').is_hidden()
  print(page.locator('#etitle').text_content(),flush=True)
  page.screenshot(path='dist/'+name+'.png',timeout=60000)
  page.keyboard.press('Escape')
  assert page.locator('#event').is_hidden()
 page.keyboard.press('j')
 page.locator('#hub button',has_text='全城').click()
 page.evaluate('step()')
 page.screenshot(path='dist/Pursuit.png',timeout=60000)
 assert len(page.locator('#wanted svg').all())==3
 browser.close()
 assert isinstance(result,list) and len(result)>=32 and not errors,errors
