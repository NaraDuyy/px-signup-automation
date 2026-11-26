"""Minimal local HTTP proxy that injects Proxy-Authorization upstream.

Chrome's --proxy-server cannot carry credentials, so point Chrome at
127.0.0.1:PORT and this forwards to the real gateway with the auth header.
Handles CONNECT (https) and absolute-URI GET/POST.

    python3 authproxy.py 8899 na-dc.vaultproxies.com:10808 USER:PASS
"""
import base64
import select
import socket
import socketserver
import sys
import threading

LISTEN = int(sys.argv[1])
UPSTREAM_HOST, UPSTREAM_PORT = sys.argv[2].split(":")
CREDS = sys.argv[3]
AUTH = "Basic " + base64.b64encode(CREDS.encode()).decode()


class Handler(socketserver.BaseRequestHandler):
    def handle(self):
        data = self.request.recv(65535)
        if not data:
            return
        head = data.split(b"\r\n\r\n", 1)[0].decode("latin-1")
        first = head.split("\r\n")[0]
        method, target, _ = (first.split(" ") + ["", "", ""])[:3]

        if method.upper() == "CONNECT":
            upstream = socket.create_connection((UPSTREAM_HOST, int(UPSTREAM_PORT)), timeout=30)
            req = (f"CONNECT {target} HTTP/1.1\r\nHost: {target}\r\n"
                   f"Proxy-Authorization: {AUTH}\r\n\r\n").encode()
            upstream.sendall(req)
            resp = upstream.recv(4096)
            if b" 200 " not in resp.split(b"\r\n")[0] + b" ":
                self.request.sendall(resp)
                upstream.close()
                return
            self.request.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            self._pump(self.request, upstream)
        else:
            upstream = socket.create_connection((UPSTREAM_HOST, int(UPSTREAM_PORT)), timeout=30)
            lines = head.split("\r\n")
            lines.insert(1, f"Proxy-Authorization: {AUTH}")
            body = data.split(b"\r\n\r\n", 1)[1] if b"\r\n\r\n" in data else b""
            upstream.sendall(("\r\n".join(lines) + "\r\n\r\n").encode("latin-1") + body)
            self._pump(self.request, upstream, close_after=True)

    def _pump(self, a, b, close_after=False):
        try:
            while True:
                r, _, _ = select.select([a, b], [], [], 60)
                if not r:
                    break
                for s in r:
                    chunk = s.recv(65535)
                    if not chunk:
                        return
                    (b if s is a else a).sendall(chunk)
                if close_after:
                    return
        except Exception:
            pass
        finally:
            try:
                b.close()
            except Exception:
                pass


class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    print(f"auth proxy on 127.0.0.1:{LISTEN} -> {UPSTREAM_HOST}:{UPSTREAM_PORT}", flush=True)
    Server(("127.0.0.1", LISTEN), Handler).serve_forever()
