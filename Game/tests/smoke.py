"""Offline interaction checks and reproducible game screenshots. Run from project root."""
from playwright.sync_api import sync_playwright
from pathlib import Path
import time,shutil
with sync_playwright() as p:
    browser=p.chromium.launch(executable_path=shutil.which('chromium'),args=['--enable-unsafe-swiftshader'])
    faults=[]
    page=browser.new_page(viewport=dict(width=1360,height=768))
    page.on('pageerror',lambda e:print(faults.append(str(e)),str(e),flush=True))
    page.on('console',lambda m:print(m.text[:1200],flush=True) or faults.append(m.text[:800]) if m.type=='error' else None)
    def offline(route):
        name=route.request.url.split('/')[-1]
        if name in ['check.html','index.html']:
            route.fulfill(content_type='text/html',path='dist/'+name)
        else:
            route.abort()
    page.route('**/*',offline)
    page.goto('http://localhost:3000/check.html')
    page.wait_for_function('window.testResult',timeout=60000)
    result=page.evaluate('window.testResult')
    print(result,flush=True)
    assert isinstance(result,list) and len(result)>=15
    page.evaluate('localStorage.clear()')
    page.add_init_script("""let step;const raf=window.requestAnimationFrame.bind(window);
        window.requestAnimationFrame=fn=>{if(fn.name&&fn.toString().includes('requestAnimationFrame(')){step=fn;return 1;}return raf(fn)};
        window.advance=()=>{if(step)step(performance.now())}""")
    page.goto('http://localhost:3000/index.html')
    page.wait_for_selector('#hud',timeout=90000)
    def frame():
        page.evaluate('advance()')
    def orbit(pixels,height=0):
        page.mouse.move(680,350)
        page.mouse.down()
        page.mouse.move(680+pixels,350+height)
        page.mouse.up()
        frame()
    def snap(name):
        page.screenshot(path='screenshots/'+name+'.png',timeout=90000)
        print(name,'captured',flush=True)
    snap('Colaba')
    page.keyboard.press('p')
    assert page.is_hidden('#hud')
    for dest,filename in [('east','Dharavi'),('west','Malabar-Hill'),('center','Market')]:
        page.keyboard.press('m')
        page.locator('#'+dest).click()
        frame()
        snap(filename)
        if dest=='west':
            orbit(-170,-45)
            snap('Promenade')
        if dest=='east':
            orbit(104,-43)
            snap('Tenements')
    page.mouse.wheel(0,-1020)
    orbit(-478,-34)
    snap('Traveller')
    page.mouse.wheel(0,1020)
    orbit(478,34)
    page.keyboard.press('p')
    page.keyboard.press('f')
    frame()
    assert page.locator('#speed').inner_text().strip()
    snap('Drive')
    page.keyboard.press('m')
    snap('Map')
    page.locator('#center').click()
    page.keyboard.press('p')
    page.keyboard.press('n')
    for _ in range(4):frame()
    snap('Night')
    browser.close()
    assert not faults,faults
