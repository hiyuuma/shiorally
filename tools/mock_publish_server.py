#!/usr/bin/env python3
"""Serve the assembled site with a /manus-storage 307 redirect for local testing.

The redirect target omits Access-Control-Allow-Origin unless the request has an
Origin header, matching the CloudFront behavior that breaks same-origin fetch.
"""
import http.server
import os
import socketserver
import sys
from urllib.parse import urlparse

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "site")
PORT = int(os.environ.get("PORT", "3001"))

MIME = {
    ".html": "text/html; charset=utf-8",
    ".js": "text/javascript; charset=utf-8",
    ".wasm": "application/wasm",
    ".pck": "application/octet-stream",
    ".png": "image/png",
    ".webp": "image/webp",
    ".ogg": "audio/ogg",
    ".woff2": "font/woff2",
    ".json": "application/json",
}


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))

    def _cors(self):
        if self.headers.get("Origin"):
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Expose-Headers", "Content-Length, Content-Range")

    def do_HEAD(self):
        self._serve(head_only=True)

    def do_GET(self):
        self._serve(head_only=False)

    def _serve(self, head_only=False):
        path = urlparse(self.path).path
        if path.startswith("/manus-storage/"):
            name = os.path.basename(path)
            self.send_response(307)
            self.send_header("Location", "/cdn/" + name)
            self.send_header("Content-Length", "0")
            self._cors()
            self.end_headers()
            return

        if path.startswith("/cdn/"):
            name = os.path.basename(path)
            file_path = os.path.join(ROOT, name)
            if not os.path.isfile(file_path):
                self.send_error(404)
                return
            size = os.path.getsize(file_path)
            start, end = 0, size - 1
            status = 200
            range_header = self.headers.get("Range")
            if range_header and range_header.startswith("bytes="):
                spec = range_header[6:].split(",")[0]
                a, _, b = spec.partition("-")
                if a:
                    start = int(a)
                if b:
                    end = int(b)
                if start >= size:
                    self.send_response(416)
                    self.send_header("Content-Range", f"bytes */{size}")
                    self.end_headers()
                    return
                end = min(end, size - 1)
                status = 206
            length = end - start + 1
            self.send_response(status)
            ext = os.path.splitext(file_path)[1].lower()
            self.send_header("Content-Type", MIME.get(ext, "application/octet-stream"))
            self.send_header("Content-Length", str(length))
            self.send_header("Accept-Ranges", "bytes")
            if status == 206:
                self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
            self._cors()
            self.end_headers()
            if head_only:
                return
            with open(file_path, "rb") as fh:
                fh.seek(start)
                remaining = length
                while remaining > 0:
                    chunk = fh.read(min(1024 * 256, remaining))
                    if not chunk:
                        break
                    self.wfile.write(chunk)
                    remaining -= len(chunk)
            return

        if path == "/":
            path = "/index.html"
        file_path = os.path.join(ROOT, path.lstrip("/"))
        if not os.path.isfile(file_path):
            self.send_error(404)
            return
        with open(file_path, "rb") as fh:
            body = fh.read()
        self.send_response(200)
        ext = os.path.splitext(file_path)[1].lower()
        self.send_header("Content-Type", MIME.get(ext, "application/octet-stream"))
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if not head_only:
            self.wfile.write(body)


class ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


if __name__ == "__main__":
    print(f"serving {ROOT} on 0.0.0.0:{PORT}", flush=True)
    with ThreadingServer(("0.0.0.0", PORT), Handler) as httpd:
        httpd.serve_forever()
