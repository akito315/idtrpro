"""Run after building both projects. Chromium stays offline."""
from playwright.sync_api import sync_playwright
import shutil
with sync_playwright() as api:
 browser=api.chromium.launch(executable_path=shutil.which('chromium'),args=['--enable-unsafe-swiftshader'])
 page=browser.new_page(viewport=dict(width=1360,height=768))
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
 def wait(f,expr):f.wait_for_function(expr,polling=100,timeout=45000)
 page.goto('http://localhost:3000/index.html')
 wait(page,'document.getElementById("loading").hidden')
 original=page.locator('#mission').text_content()
 print('city',original,'near tuk',not page.locator('#race').is_hidden(),flush=True)
 page.screenshot(path='dist/City.png')
 page.keyboard.press('b')
 wait(page,"document.querySelector('#survival')")
 child=page.frames[1]
 wait(child,'document.getElementById("go") && !document.getElementById("go").disabled')
 print('traffic',child.locator('#title').text_content(),flush=True)
 page.keyboard.down('w')
 child.evaluate("step(1)")
 page.keyboard.up('w')
 assert child.locator('#panel').is_hidden()
 page.screenshot(path='dist/Traffic.png')
 page.keyboard.press('Space')
 child.evaluate("step(3)")
 assert child.locator('#ready').text_content()!='可用'
 page.screenshot(path='dist/Horn.png')
 page.keyboard.press('Escape')
 assert '暫停' in child.locator('#title').text_content()
 page.keyboard.press('Escape')
 page.keyboard.press('b')
 wait(page,"!document.querySelector('#survival')")
 page.evaluate("step()")
 assert original==page.locator('#mission').text_content()
 print('returned',page.locator('#toast').text_content(),flush=True)
 page.keyboard.press('Escape')
 page.evaluate("document.querySelector('#challenge').click()")
 wait(page,"!!document.querySelector('#survival')")
 child=page.frames[1]
 wait(child,'document.getElementById("go") && !document.getElementById("go").disabled')
 child.evaluate("document.querySelector('#back').click()")
 wait(page,"!document.querySelector('#survival')")
 page.goto('http://localhost:3000/check.html')
 wait(page,'window.testResult')
 result=page.evaluate('window.testResult')
 print(result,flush=True)
 assert isinstance(result,list) and len(result)>=15
 browser.close()
 assert not errors,errors
