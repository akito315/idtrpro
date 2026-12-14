"""Read the model build in a browser without rendering or sending data over the network."""
from playwright.sync_api import sync_playwright
from pathlib import Path
import json,base64,sys,shutil
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
with sync_playwright() as p:
    browser=p.chromium.launch(executable_path=shutil.which('chromium'))
    page=browser.new_page()
    page.on('pageerror',lambda e:print('error',e,flush=True))
    url='http://localhost:3000/model.html'
    page.route('**/*',lambda route:route.fulfill(content_type='text/html',path='dist/model.html') if route.request.url==url else route.abort())
    page.goto(url)
    page.wait_for_function('window.modelData')
    info=page.evaluate('modelData')
    print('Objects',len(info['objects']),'unique meshes',len(info['meshes']),'vertices',info['verts'],'triangles',info['faces'],'bytes',info['top'],flush=True)
    (out/'mesh.json').write_text(json.dumps(info))
    (out/'lettering.png').write_bytes(base64.b64decode(page.evaluate("atlas.split(',')[1]")))
    if page.evaluate('typeof branches!=="undefined"'):(out/'branches.png').write_bytes(base64.b64decode(page.evaluate("branches.split(',')[1]")))
    with (out/'mesh.bin').open('wb') as f:
        for off in range(0,info['top'],524288):
            f.write(base64.b64decode(page.evaluate('n=>getChunk(n)',off)))
    browser.close()
