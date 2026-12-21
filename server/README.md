# Deploying the lobby server

One small headless Godot process (`scripts/net/server_main.gd`: the lobby and relay,
no game logic) behind Caddy, which holds the TLS certificate. Players' browsers
connect to `wss://play.quadri.games/lobby`.

```
browser / game --wss:443--> Caddy --ws:8910 (this machine only)--> draft-lobby (Godot)
```

## One-time setup

**1. DNS** (where `quadri.games` is registered, or Cloudflare if its DNS is there).
Add two records for the subdomain `play`:

| type | name | value |
|------|------|-------|
| A    | play | 188.245.20.53 |
| AAAA | play | 2a01:4f8:1c16:6633::1 (check with `ip -6 addr` on the server) |

If the DNS is on Cloudflare, set the records to **DNS only** (grey cloud) at first,
so Caddy can get its certificate. Wait a few minutes, then `nslookup play.quadri.games`.

**2. Build the bundle** on your PC (from the project folder):

```
python tools/build_server.py
```

**3. Copy three things to the server** (use your own user and key):

```
scp build/draft-server.tar.gz server/install.sh server/draft-lobby.service server/Caddyfile root@188.245.20.53:~/draft/
```

(`mkdir ~/draft` on the server first, or scp into any folder.)

**4. On the server** (any Linux with systemd; the script uses whatever package
manager is there and downloads Caddy and Godot itself):

```
cd ~/draft
sudo bash install.sh play.quadri.games
curl -i https://play.quadri.games/        # "Draft Quadrint lobby server"
```

The Hetzner firewall (if you made one in the console) must allow inbound TCP 22, 80
and 443. Port 80 is needed for the certificate; the lobby port 8910 stays private.

## Updating

**The server and the game must speak the same protocol** (`DDLobbyServer.PROTOCOL`, now 2:
it gained matchmaking). A game built from this version cannot use a server running the
earlier one; it will say the versions differ. Update the server whenever `scripts/net/`
changes:

Rebuild the bundle, scp `draft-server.tar.gz` again, `sudo bash install.sh` again.
It replaces the bundle and restarts the service; lobbies in progress are dropped
(they live in memory), so do it between playtests. The server only restarts when
`scripts/net/` changes; a game update does not need it unless the protocol changed
(`DDLobbyServer.PROTOCOL`) or you set a build id (below).

## Looking at it

```
systemctl status draft-lobby
journalctl -u draft-lobby -f            # one counters line a minute
journalctl -u caddy -f
```

## Build id

Clients and server must run the same game code for lockstep. Set
`application/config/version` in `project.godot` for a release and add `--build=<same>`
to `ExecStart` in `draft-lobby.service`; a client with another build is refused with
a clear message. With no `--build` the server lets any client in (fine while testing).

## Trying it before DNS is ready

On the server: `curl -i http://127.0.0.1:8910/` is not an HTTP page (it is a
WebSocket port), but from your PC the game can be pointed anywhere with
`--server=ws://188.245.20.53:8910` **only if** you also change `--bind=127.0.0.1`
to `--bind=*` in the service and open port 8910, which browsers will refuse from an
https page anyway. Simplest is to wait for the DNS records.
