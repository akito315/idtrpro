"""Check the HTTP response, game launch and controls on the actual preview server."""
from pathlib import Path
from playwright.sync_api import sync_playwright
import shutil
from urllib.request import build_opener, ProxyHandler
from urllib.error import HTTPError

base = "http://127.0.0.1:3000"
client = build_opener(ProxyHandler({}))
game = Path("dist/index.html").read_bytes()
for path in ["/", "/play/", "/index.html", "/Mumbai-Rush.html", "/dist/index.html"]:
    with client.open(base+path) as resp:
        assert resp.status == 200 and resp.read() == game
        print(path, resp.status, "exact game build",flush=True)
try:
    client.open(base+"/src/main.js")
    raise AssertionError("source files should not be accessible")
except HTTPError as e:
    assert e.code == 404

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path=shutil.which("chromium"),
                                args=["--enable-unsafe-swiftshader"])
    tab = browser.new_page(viewport={"width":960,"height":540})
    errors=[]
    tab.on("pageerror",lambda e:errors.append(str(e)))
    tab.on("console",lambda msg:errors.append(msg.text) if msg.type=="error" and "favicon" not in msg.text else None)
    reply=tab.goto(base+"/",timeout=90000)
    assert reply.status == 200 and reply.body() == game
    tab.wait_for_selector("#hud",timeout=90000)
    print(tab.title(),tab.locator("#mission").inner_text(),flush=True)
    tab.keyboard.press("f")
    tab.wait_for_function("document.querySelector('#speed').innerText.trim().length>0",timeout=60000)
    print("Entered vehicle",tab.locator("#speed").inner_text(),flush=True)
    tab.keyboard.press("m")
    tab.wait_for_selector("#mapMenu",timeout=60000)
    print("Map visible",flush=True)
    browser.close()
    assert not errors,errors
