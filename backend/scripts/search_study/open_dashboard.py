"""Open the private dashboard with a live SSH journal stream on this Mac."""
import http.server
import json
import os
from pathlib import Path
import re
import secrets
import selectors
import subprocess
import webbrowser

FOLDER = Path.home()/'Projects/findez-release-archives/search-intelligence-dec16'
REMOTE = '/home/ubuntu/findez-compare-dec16/intelligence'
SSH = ['ssh','-T','-o','BatchMode=yes','-o','ConnectTimeout=8',
       '-o','ServerAliveInterval=10','-o','ServerAliveCountMax=2','findez']


class Dashboard(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass  # Keep the private URL out of access logs.

    def do_GET(self):
        root = self.server.private_path
        if self.headers.get('Host') != f'127.0.0.1:{self.server.server_port}':
            return self.send_error(403)
        if self.path not in (root,root+'events'):
            return self.send_error(404)
        stream=self.path.endswith('/events')
        self.send_response(200)
        self.send_header('Content-Type','text/event-stream' if stream else 'text/html; charset=utf-8')
        self.send_header('Cache-Control','no-store')
        self.send_header('Referrer-Policy','no-referrer')
        self.send_header('X-Frame-Options','DENY')
        self.end_headers()
        if not stream:
            self.wfile.write(self.server.dashboard)
            return
        cursor=self.headers.get('Last-Event-ID','')
        # SSH assembles remote arguments as a shell command. Pass the cursor on stdin.
        command=SSH+[f'python3 -u {REMOTE}/live_prompt_feed.py --stdin']
        with subprocess.Popen(command,stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                              stderr=subprocess.DEVNULL,bufsize=0) as proc:
            try:
                proc.stdin.write((cursor[:512]+'\n').encode())
                proc.stdin.close()
                with selectors.DefaultSelector() as poll:
                    poll.register(proc.stdout,selectors.EVENT_READ)
                    buf=b''
                    while True:
                        if not poll.select(timeout=5):
                            self.wfile.write(b': heartbeat\n\n')
                        else:
                            chunk=os.read(proc.stdout.fileno(),65536)
                            if not chunk:
                                break
                            buf+=chunk
                            while b'\n' in buf:
                                line,buf=buf.split(b'\n',1)
                                identity,event=json.loads(line)
                                if not re.fullmatch(r'[A-Za-z0-9_:;=.\-]{1,512}',identity):
                                    continue
                                self.wfile.write(f'id: {identity}\ndata: {json.dumps(event)}\n\n'.encode())
                        self.wfile.flush()
            except (BrokenPipeError,ConnectionResetError):
                pass
            finally:
                proc.terminate()


def main():
    os.umask(0o077)
    FOLDER.mkdir(parents=True,exist_ok=True)
    dashboard=subprocess.check_output(SSH+[f'cat {REMOTE}/reports/dashboard.html'])
    if b'id="live-profiles"' not in dashboard:
        raise SystemExit('The operator dashboard has not been updated yet.')
    path=FOLDER/'live-dashboard.html'
    tmp=path.with_suffix('.'+secrets.token_hex(4)+'.tmp')
    tmp.write_bytes(dashboard)
    tmp.replace(path)
    with http.server.ThreadingHTTPServer(('127.0.0.1',0),Dashboard) as server:
        server.private_path='/'+secrets.token_urlsafe(32)+'/'
        server.dashboard=dashboard
        url=f'http://127.0.0.1:{server.server_port}{server.private_path}#profiling'
        webbrowser.open(url)
        print('Live FindEZ profiling is open. Leave this window open while viewing.',flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__=='__main__':
    main()
