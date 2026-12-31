"""Minimal Supervisor API and Home Assistant to test apps with.

The environment variable OPTIONS contains the options of the app as JSON.
"""

import json
import os
import socket
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

VERSION = {"version": "1.0", "version_latest": "1.0", "update_available": False}
APP = {"slug": "test", "name": "Test", "state": "stopped"}
RESPONSES = {
    "/addons/self/options/config": json.loads(os.environ["OPTIONS"]),
    "/core/info": VERSION
    | {"ip_address": socket.gethostbyname(socket.gethostname()), "port": 8123, "ssl": False},
    "/supervisor/info": VERSION | {"addons": [VERSION | APP]},
    "/os/info": VERSION,
    "/resolution/info": {"unhealthy": [], "issues": []},
    "/addons/test/info": APP | {"boot": "auto", "startup": "system"},
}


class Supervisor(BaseHTTPRequestHandler):
    def do_GET(self):
        data = RESPONSES.get(self.path)
        body = json.dumps({"result": "ok" if data else "error", "data": data or {}}).encode()
        self.send_response(200 if data else 404)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


class HomeAssistant(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Length", "0")
        self.end_headers()


supervisor = ThreadingHTTPServer(("", 80), Supervisor)
threading.Thread(target=ThreadingHTTPServer(("", 8123), HomeAssistant).serve_forever).start()
print("ready")
supervisor.serve_forever()
