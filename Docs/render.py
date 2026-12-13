"""Make A4 reading copies. Needs Chromium, pandoc, Python Playwright and Noto Sans CJK TC."""
import base64,shutil,subprocess,re
from pathlib import Path
from playwright.sync_api import sync_playwright
root=Path(__file__).resolve().parent
css="""
@page{size:A4;margin:0}
*{box-sizing:border-box;-webkit-print-color-adjust:exact}
body{margin:0;background:white;color:#202933;font-family:"Noto Sans CJK TC","Microsoft JhengHei",sans-serif;line-height:1.6}
section{width:210mm;height:297mm;padding:13mm 15mm 13mm;position:relative;break-after:page;overflow:hidden}
section:last-child{break-after:auto}
article{font-size:15px}
strong{color:#153d44}p,ul,ol{margin:.52em 0}
h1,h2,h3{break-after:avoid;line-height:1.3}
h1{color:#132b33;font-size:2.12em;letter-spacing:.01em;margin:.55em 0 .42em}
h2{color:#126567;font-size:1.26em;margin:1.19em 0 .45em;border-left:.23em solid #f7b23b;padding-left:.58em}
h3{color:#5a3b22;font-size:1.12em}
header,footer{display:flex;justify-content:space-between;align-items:center;font:700 11px Arial,sans-serif;letter-spacing:.14em;color:#176669}
header{border-bottom:2px solid #172d38;padding:0 0 3mm}
header b{font-size:10.5px;padding:6px 11px;background:#172d38;color:#ffce6b;border-left:5px solid #ffb026}
footer{position:absolute;bottom:9mm;left:15mm;right:15mm;border-top:1px solid #b4bfbf;padding-top:3mm}
table{border-collapse:collapse;width:100%;font-size:.94em;margin:.8em 0}
col{width:auto!important}td,th{padding:.34em .66em;text-align:left;vertical-align:top;line-height:1.55}
th{background:#153841;color:#fff7e6;font-weight:600}
td{border-bottom:1px solid #cedcdb}
tr:nth-child(even) td{background:#f3f6f5}
td:first-child{font-weight:bold;color:#145b60;min-width:6.2em}
figure{margin:1.15em 0 .5em}img{width:100%;display:block;border-radius:5px}
figcaption{color:#45646b;font-size:.78em;margin-top:.45em}
blockquote{background:#fff3da;padding:.58em 1em;margin:1em 0;border-left:3px solid #ffb042;font-size:.94em}
li{margin-bottom:.38em}li::marker{color:#b6640c;font-weight:bold}
ul,ol{padding-left:1.5em}
code{color:#06696a;overflow-wrap:anywhere;font-family:monospace;font-size:.96em}
a{color:#16676e;text-decoration-color:#dbad60;text-underline-offset:3px}
"""
def embed(m):
 file=(root/m.group(1)).resolve()
 return 'src="data:image/png;base64,'+base64.b64encode(file.read_bytes()).decode()+'"'
with sync_playwright() as p:
 browser=p.chromium.launch(executable_path=shutil.which('chromium'))
 page=browser.new_page()
 for filename,heading in [('Design','GAME DESIGN'),('UE5','UE 5.5   /   ENGINEERING')]:
  chunks=(root/(filename+'.md')).read_text().split('\n---\n')
  doc='<html lang="zh-HK"><meta charset="utf-8"><style>'+css+'</style><body>'
  for ix,part in enumerate(chunks):
   data=subprocess.run(['pandoc','-f','markdown-smart','-t','html5','--wrap=none'],input=part,text=True,capture_output=True,check=True).stdout
   data=re.sub('src="([^"]+)"',embed,data)
   doc+=f'<section><header><b>INDIA TRAVEL SIMULATOR</b><span>{heading}</span></header><article>{data}</article><footer><span>MUMBAI　 /　 0.6</span><span>{ix+1:02d}　/　{len(chunks):02d}</span></footer></section>'
  page.set_content(doc+'</body></html>')
  page.evaluate('document.fonts.ready')
  result=page.evaluate("""Array.from(document.querySelectorAll('article')).map(a=>{
    let f=a.nextElementSibling;let size=16.4;a.style.fontSize=size+'px'
    let free=()=>f.getBoundingClientRect().top-a.getBoundingClientRect().bottom
    while(free()<18&&size>9){size-=.1;a.style.fontSize=size+'px'}
    return [+size.toFixed(1),Math.floor(free()),a.querySelectorAll("tr").length]
  })""")
  print(filename,result)
  assert min(t[1] for t in result)>12
  page.pdf(path=str(root/(filename+'.pdf')),format='A4',print_background=True,prefer_css_page_size=True,outline=True)
 browser.close()
