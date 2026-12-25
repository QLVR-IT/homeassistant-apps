"""Minimal Supervisor API and Home Assistant for the smoke test."""

import json
import os
import socket
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

VERSION = {"version": "1.0", "version_latest": "1.0", "update_available": False}
APP = {"slug": "test", "name": "Test", "state": "stopped"}
RESPONSES = {
    "/addons/self/options/config": {
        "server": "0.0.0.0/0",
        "hostname": "smoke",
        "tlspsk_identity": "smoke",
        "tlspsk_secret": os.environ["PSK"],
        "debug_level": 3,
        "allow_remote_commands": False,
    },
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
