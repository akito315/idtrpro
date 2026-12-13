"""Serve the single-file build and screenshots only on the configured private preview."""
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse
import os
os.chdir(Path(__file__).resolve().parent.parent)
class GameHandler(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control","no-store")
        self.send_header("X-Content-Type-Options","nosniff")
        super().end_headers()
    def send_head(self):
        path=urlparse(self.path).path
        if path in ('/','/index.html','/Mumbai-Rush.html','/play','/play/','/dist/index.html'):
            self.path='/dist/index.html'
        elif path=='/screenshots/' or path not in {f'/screenshots/{i.name}' for i in Path('screenshots').glob('*.png')}:
            self.send_error(404)
            return None
        return super().send_head()
ThreadingHTTPServer(('0.0.0.0',3000),GameHandler).serve_forever()
