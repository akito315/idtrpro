"""Create a portable Windows x64 build, verifying the pinned Electron archive first."""
import hashlib, json, struct, sys, zipfile
from pathlib import Path

root=Path(__file__).resolve().parents[1]
ver='45.7.0'
digest='911cf1d9f6f0af55971f53a3e316b5c22706eaba6c54095f976446932c3cfd82'
source=Path(sys.argv[1])
if hashlib.sha256(source.read_bytes()).hexdigest()!=digest:
    raise ValueError('Expected official electron-v'+ver+'-win32-x64.zip')
target=Path(sys.argv[2]) if len(sys.argv)>2 else root/'dist/India-Travel-Simulator-Windows-x64.zip'
app='India Travel Simulator/'
def put(archive,name,data):
    item=zipfile.ZipInfo(app+name)
    item.create_system=0
    item.external_attr=32
    archive.writestr(item,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=5)
with zipfile.ZipFile(source) as release,zipfile.ZipFile(target,'w') as archive:
    for f in release.infolist():
        name=f.filename
        if f.is_dir() or name in ['resources/default_app.asar','default_app.asar']:continue
        if name=='electron.exe':name='India Travel Simulator.exe'
        put(archive,name,release.read(f))
    for f in ['main.cjs','icon.png','package.json']:
        put(archive,'resources/app/'+f,(root/'desktop'/f).read_bytes())
    put(archive,'resources/app/index.html',(root/'dist/index.html').read_bytes())
    put(archive,'START.txt',b'\xef\xbb\xbf'+(root/'desktop/START.txt').read_text().replace('\n','\r\n').encode())
with zipfile.ZipFile(target) as archive:
    assert not archive.testzip()
    binary=archive.read(app+'India Travel Simulator.exe')
    off=struct.unpack_from('<I',binary,60)[0]
    assert binary[:2]==b'MZ' and binary[off:off+4]==b'PE\0\0' and struct.unpack_from('<H',binary,off+4)[0]==0x8664
    pkg=json.loads(archive.read(app+'resources/app/package.json'))
    assert archive.read(app+'resources/app/'+pkg['main'])==(root/'desktop/main.cjs').read_bytes()
    assert archive.read(app+'resources/app/index.html')==(root/'dist/index.html').read_bytes()
    print('Windows x64 PE, ZIP CRC, game and boot files checked',target.stat().st_size,'bytes')
