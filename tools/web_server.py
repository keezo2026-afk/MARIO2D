#!/usr/bin/env python3
"""Static server for the web build. Serves correct MIME types for .wasm/.js."""
import http.server
import socketserver

PORT = 8000
WEB_DIR = "export/web"

EXTRA = {
    ".wasm": "application/wasm",
    ".js": "text/javascript",
    ".mjs": "text/javascript",
    ".pck": "application/octet-stream",
}


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB_DIR, **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, **EXTRA}

    def log_message(self, fmt, *args):
        pass


class Server(socketserver.TCPServer):
    allow_reuse_address = True


if __name__ == "__main__":
    with Server(("0.0.0.0", PORT), Handler) as httpd:
        print(f"Serving {WEB_DIR} on 0.0.0.0:{PORT}")
        httpd.serve_forever()
