"""Offline camera pass using the game renderer. Requires Chromium, Playwright and ffmpeg."""
import base64, shutil, subprocess, sys
from pathlib import Path
from playwright.sync_api import sync_playwright
folder=Path(sys.argv[1]);folder.mkdir(exist_ok=True,parents=True)
with sync_playwright() as p:
    browser=p.chromium.launch(executable_path=shutil.which('chromium'),args=['--enable-unsafe-swiftshader'])
    tab=browser.new_page(viewport={'width':800,'height':450})
    tab.on('pageerror',lambda e:print(e,flush=True))
    tab.on('console',lambda m:print(m.text[:1200],flush=True) if m.type=='error' else None)
    url='http://localhost:3000/reel.html'
    tab.route('**/*',lambda r:r.fulfill(content_type='text/html',path='dist/reel.html') if r.request.url==url else r.abort())
    tab.goto(url)
    tab.wait_for_function('typeof capturePose==="function"',timeout=90000)
    for i in range(168):
        data=tab.evaluate('capturePose()')
        (folder/f'{i:04d}.jpg').write_bytes(base64.b64decode(data))
        if not i%12:print('Recorded',i+1,flush=True)
    browser.close()
subprocess.run(['ffmpeg','-v','error','-framerate','24','-i',str(folder/'%04d.jpg'),'-threads','3','-c:v','libx264','-crf','16','-movflags','+faststart','-pix_fmt','yuv420p','-y','dist/Movement.mp4'],check=True)
