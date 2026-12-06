"""Serves build/web with caching turned off, so a rebuild always shows.
Also serves test/photos at /photos as sample photos for the preview.
Usage: python3 tool/serve.py [port]"""
import http.server, json, os, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
WEB = os.path.join(ROOT, 'build', 'web')
PHOTOS = os.path.join(ROOT, 'test', 'photos')


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cache-Control', 'no-store')
        super().end_headers()

    def log_message(self, *args):
        pass

    def translate_path(self, path):
        clean = path.split('?')[0].split('#')[0]
        if clean.startswith('/photos/'):
            return os.path.join(PHOTOS, os.path.basename(clean))
        return super().translate_path(path)

    def do_GET(self):
        if self.path.split('?')[0] == '/photos/index.json':
            names = sorted(
                f for f in os.listdir(PHOTOS)
                if f.lower().endswith(('.jpg', '.jpeg', '.png'))
            ) if os.path.isdir(PHOTOS) else []
            body = json.dumps(names).encode()
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()


os.chdir(WEB)
port = int(sys.argv[1]) if len(sys.argv) > 1 else 8130
http.server.ThreadingHTTPServer(('', port), Handler).serve_forever()
