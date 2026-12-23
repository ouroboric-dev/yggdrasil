#!/usr/bin/env python3
"""A throwaway credential gateway for the spike of 2026-12-23 (operator-journey audit, decision 6).

It listens on 127.0.0.1, forwards every request to the upstream, and replaces the client's credential with the real
one, which only this process holds. The client (Claude Code) is given a placeholder.

  gateway.py --port N [--upstream URL] [--token-var NAME] [--add-beta VALUE] [--log FILE]

The real token is read from the environment variable NAME (default CLAUDE_CODE_OAUTH_TOKEN) of this process. It is
never printed and never logged: the log holds, per request, the method, the path, the NAMES of the credential headers
the client sent, the anthropic-beta values, and the upstream's status. Plain python3, no packages. Not for use
outside the spike: one thread per request, no TLS on the listening side, no limits.
"""
import argparse
import http.client
import json
import os
import ssl
import sys
import threading
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOP = {"connection", "keep-alive", "proxy-authenticate", "proxy-authorization", "te", "trailers",
       "transfer-encoding", "upgrade", "host", "content-length"}
CRED = {"authorization", "x-api-key"}
lock = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):  # the default log would go to stderr; ours is the --log file
        pass

    def _forward(self):
        cfg = self.server.cfg
        n = int(self.headers.get("content-length") or 0)
        body = self.rfile.read(n) if n else None
        sent = sorted(k.lower() for k in self.headers.keys() if k.lower() in CRED)
        placeholder_ok = all(cfg["token"] not in (self.headers.get(k) or "") for k in sent)
        out = {k: v for k, v in self.headers.items() if k.lower() not in HOP | CRED}
        out["Authorization"] = "Bearer " + cfg["token"]
        beta = [b.strip() for b in (self.headers.get("anthropic-beta") or "").split(",") if b.strip()]
        if cfg["add_beta"] and cfg["add_beta"] not in beta:
            out["anthropic-beta"] = ",".join(beta + [cfg["add_beta"]])
        u = cfg["upstream"]
        conn = (http.client.HTTPSConnection(u.hostname, u.port or 443, context=ssl.create_default_context(), timeout=600)
                if u.scheme == "https" else http.client.HTTPConnection(u.hostname, u.port or 80, timeout=600))
        status = 0
        try:
            conn.request(self.command, self.path, body=body, headers=out)
            r = conn.getresponse()
            status = r.status
            self.send_response(r.status)
            for k, v in r.getheaders():
                if k.lower() not in HOP:
                    self.send_header(k, v)
            self.send_header("Connection", "close")
            self.end_headers()
            while True:  # stream: server-sent events must not wait for the end
                chunk = r.read1(65536)
                if not chunk:
                    break
                self.wfile.write(chunk)
                self.wfile.flush()
        except Exception as e:  # noqa: BLE001 - a spike: say what failed and go on
            status = status or 502
            try:
                self.send_error(502, "gateway: " + type(e).__name__)
            except Exception:  # noqa: BLE001
                pass
        finally:
            conn.close()
            self.close_connection = True
            with lock, open(cfg["log"], "a") as f:
                f.write(json.dumps({"method": self.command, "path": urllib.parse.urlsplit(self.path).path,
                                    "client_credential_headers": sent, "client_held_real_token": not placeholder_ok,
                                    "client_beta": beta, "added_beta": cfg["add_beta"] or None, "status": status}) + "\n")

    do_GET = do_POST = do_PUT = do_DELETE = do_PATCH = do_HEAD = _forward


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, required=True)
    ap.add_argument("--upstream", default="https://api.anthropic.com")
    ap.add_argument("--token-var", default="CLAUDE_CODE_OAUTH_TOKEN")
    ap.add_argument("--add-beta", default="")
    ap.add_argument("--log", default="gateway.log")
    a = ap.parse_args()
    token = os.environ.get(a.token_var, "")
    if not token:
        sys.exit(f"gateway: {a.token_var} is not set in the gateway's environment")
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    srv.cfg = {"upstream": urllib.parse.urlsplit(a.upstream), "token": token, "add_beta": a.add_beta, "log": a.log}
    print(f"gateway: listening on 127.0.0.1:{a.port}, upstream {a.upstream}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
