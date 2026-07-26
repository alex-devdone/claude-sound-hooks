#!/bin/bash
# Sound server: plays a sound for GET /<sound-name> on port 19432.
# Remote machines reach it through `ssh -R 19432:localhost:19432`.
# install.sh keeps this running via launchd; run it by hand to debug.
#
# It just hands the name to play-sound.sh, so the sound-name -> file mapping
# lives in exactly one place.

PORT=19432
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Claude Code sound server listening on port $PORT"
echo "SSH with: ssh -R $PORT:localhost:$PORT user@host"

PLAYER="$DIR/play-sound.sh" PORT="$PORT" python3 -c "
import http.server, os, re, socket, subprocess

PLAYER = os.environ['PLAYER']
PORT = int(os.environ['PORT'])
NAME = re.compile(r'[a-z][a-z-]{0,31}\$')  # also keeps '..' out of the path

class SoundHandler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        name = self.path.strip('/')
        if NAME.fullmatch(name):
            subprocess.Popen(['bash', PLAYER, name], env={**os.environ, 'SOUND_LOCAL': '1'},
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            status, body = 200, b'OK'
        else:
            print(f'rejected sound name: {name!r}', flush=True)
            status, body = 404, b'Not Found'
        self.send_response(status)
        self.send_header('Content-Length', len(body))
        self.send_header('Connection', 'close')
        self.end_headers()
        self.wfile.write(body)
        self.wfile.flush()

    def log_message(self, format, *args):
        print(args[0], flush=True)  # launchd buffers stdout otherwise

class DualStackHTTPServer(http.server.HTTPServer):
    address_family = socket.AF_INET6
    def server_bind(self):
        self.socket.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 0)
        super().server_bind()

try:
    server = DualStackHTTPServer(('::', PORT), SoundHandler)
except OSError:
    server = http.server.HTTPServer(('', PORT), SoundHandler)
print(f'ready on port {PORT}', flush=True)
server.serve_forever()
"
