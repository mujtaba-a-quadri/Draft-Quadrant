#!/usr/bin/env python3
"""Talk to the live lobby server with a bare-bones WebSocket client (no Godot):
hello, create a lobby, join it from a second connection, relay one input.

    python tools/live_check.py [host] [--ip 188.245.20.53]

`--ip` connects to that address but still verifies the certificate for the host
name, for when your own DNS has not caught up yet.
"""
import argparse, base64, json, os, socket, ssl, struct, sys, time, urllib.request


class WS:
    def __init__(self, host, ip):
        raw = socket.create_connection((ip or host, 443), 10)
        ctx = ssl.create_default_context()
        self.s = ctx.wrap_socket(raw, server_hostname=host)
        key = base64.b64encode(os.urandom(16)).decode()
        self.s.sendall((f"GET /lobby HTTP/1.1\r\nHost: {host}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                        f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
        head = b""
        while b"\r\n\r\n" not in head:
            head += self.s.recv(1)
        assert b" 101 " in head.split(b"\r\n")[0], head

    def send(self, obj):
        data = json.dumps(obj).encode()
        mask = os.urandom(4)
        n = len(data)
        hdr = bytes([0x81]) + (bytes([0x80 | n]) if n < 126 else bytes([0x80 | 126]) + struct.pack(">H", n))
        self.s.sendall(hdr + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))

    def recv(self, timeout=8):
        self.s.settimeout(timeout)
        b = self.s.recv(2)
        n = b[1] & 0x7F
        if n == 126:
            n = struct.unpack(">H", self.s.recv(2))[0]
        data = b""
        while len(data) < n:
            data += self.s.recv(n - len(data))
        return json.loads(data)

    def recv_type(self, t):
        for _ in range(10):
            m = self.recv()
            if m.get("t") == t:
                return m
        raise AssertionError("no " + t)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("host", nargs="?", default="play.quadri.games")
    ap.add_argument("--ip", default="")
    a = ap.parse_args()
    t0 = time.time()
    # the lobby only lets in the build the site is serving
    try:
        with urllib.request.urlopen(f"https://{a.host}/build.txt", timeout=10) as r:
            text = r.read().decode().strip()
        build = text if len(text) == 12 else "dev"
    except OSError:
        build = "dev"
    h = WS(a.host, a.ip)
    h.send({"t": "hello", "v": 2, "build": build, "name": "live-check-host"})
    print("welcome:", h.recv_type("welcome"))
    h.send({"t": "create", "max": 4})
    lobby = h.recv_type("lobby")
    code = lobby["code"]
    print("lobby code", code, "seat", lobby["you"], "max", lobby["max"])
    g = WS(a.host, a.ip)
    g.send({"t": "hello", "v": 2, "build": build, "name": "live-check-guest"})
    g.recv_type("welcome")
    g.send({"t": "join", "code": code.lower()})
    gl = g.recv_type("lobby")
    print("guest joined as seat", gl["you"], "seats:", [s["name"] for s in gl["seats"]])
    g.send({"t": "relay", "kind": "input", "to": -1, "data": {"tick": 5, "cmd": {"t": "deploy"}}})
    r = h.recv_type("relay")
    print("host received relay from seat", r["from"], r["data"])
    g.send({"t": "join", "code": "ZZZZZ"})  # already seated, so refused
    print("a second join while seated is refused:", g.recv_type("error")["code"])
    # matchmaking: start the run, both stand at a monster room, the server pairs them
    h.send({"t": "start", "config": {"kind": "run", "seed": 1}})
    h.recv_type("start")
    g.recv_type("start")
    h.send({"t": "wait", "floor": 2, "x": 1})
    g.send({"t": "wait", "floor": 5, "x": 3})
    ph = h.recv_type("paired")
    pg = g.recv_type("paired")
    assert ph["match"] == pg["match"] and ph["host"] == 0, (ph, pg)
    print("paired on match", ph["match"], "host seat", ph["host"])
    print("LIVE OK in %.2fs" % (time.time() - t0))


if __name__ == "__main__":
    main()
