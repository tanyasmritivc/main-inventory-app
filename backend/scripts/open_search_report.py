"""Open the FindEZ operator report over the operator's existing SSH connection."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import secrets
import subprocess
import webbrowser

FILES = {'index.html':'text/html; charset=utf-8','comparison.csv':'text/csv',
         'responses.csv':'text/csv','report.json':'application/json'}


def main():
    prefix = '/' + secrets.token_urlsafe(24) + '/'

    class Report(BaseHTTPRequestHandler):
        def log_message(self, *_):
            pass

        def do_GET(self):
            name = self.path.removeprefix(prefix)
            if not self.path.startswith(prefix) or name not in FILES:
                self.send_error(404)
                return
            try:
                content = subprocess.check_output(['ssh','-o','BatchMode=yes','-o','ConnectTimeout=5',
                    'findez','cat /home/ubuntu/findez-compare-dec16/reports/'+name], timeout=20)
            except (OSError,subprocess.SubprocessError):
                self.send_error(503,'The private FindEZ report is temporarily unavailable')
                return
            self.send_response(200)
            self.send_header('Content-Type',FILES[name])
            self.send_header('Cache-Control','no-store')
            self.send_header('Referrer-Policy','no-referrer')
            self.send_header('X-Content-Type-Options','nosniff')
            if name=='index.html':
                self.send_header('Refresh','60')
            self.end_headers()
            self.wfile.write(content)

    with ThreadingHTTPServer(('127.0.0.1',0),Report) as server:
        url = f'http://127.0.0.1:{server.server_port}'+prefix+'index.html'
        print('The private report refreshes every minute. Close this window to disconnect.',flush=True)
        webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__=='__main__':
    main()
