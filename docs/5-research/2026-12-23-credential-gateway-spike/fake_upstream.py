#!/usr/bin/env python3
"""A fake upstream for the gateway's self-test: it answers with what it received, as a stream of two chunks."""
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_POST(self):
        n = int(self.headers.get("content-length") or 0)
        self.rfile.read(n)
        body = json.dumps({"authorization": self.headers.get("authorization"), "x_api_key": self.headers.get("x-api-key"),
                           "beta": self.headers.get("anthropic-beta"), "version": self.headers.get("anthropic-version")})
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(body)))
        self.end_headers()
        self.wfile.write(body.encode())


HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
