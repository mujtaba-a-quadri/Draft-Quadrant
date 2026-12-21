# Deploying the web game and lobby server

Caddy holds the TLS certificate, serves the web export and passes `/lobby` to one
small headless Godot process (`scripts/net/server_main.gd`: the lobby and relay,
no game logic). Players' browsers connect to `wss://play.quadri.games/lobby`.

```
push to main --> GitHub Actions (tests, export) --> release "web-latest"
server: draft-update.timer (every 2 min) --> update.sh --> /srv/draft/current
browser --https/wss:443--> Caddy --> the game's files, or /lobby --> draft-lobby:8910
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

**2. Push to GitHub** and wait for the `web` workflow (Actions tab) to pass.

**3. Copy this folder to the server** (from the project folder; `mkdir ~/draft` on
the server first):

```
scp server/* root@188.245.20.53:~/draft/
```

**4. On the server** (any Linux with systemd):

```
cd ~/draft
sudo bash install.sh play.quadri.games
```

The Hetzner firewall (if you made one in the console) must allow inbound TCP 22, 80
and 443. Port 80 is needed for the certificate; the lobby port 8910 stays private.

## Updating

Push to `main`. Within a few minutes the server has the new game and lobby; a
reload of the page gets it. A failed test or export leaves the old build live.
Each deploy restarts the lobby, so lobbies in progress are dropped (they live in
memory): do not push during a playtest. Pushes touching only `.md`, `docs/` or
`mockups/` do not deploy.

Run `install.sh` again only when a file in `server/` changes.

## Looking at it

```
systemctl status draft-lobby
journalctl -u draft-lobby -f            # one counters line a minute
journalctl -u caddy -f
journalctl -u draft-update            # deploys
cat /srv/draft/deployed               # the live build (a commit id)
```

## Build id

Clients and server must run the same game code for lockstep. The workflow stamps
the commit id into `application/config/version` and `update.sh` passes the same id
to the lobby as `--build`, so an old tab is refused with a clear message. A copy
run from the editor has the id `dev` and is refused too: use a local server for
that (`--server=ws://127.0.0.1:8910`).

## Trying it before DNS is ready

On the server: `curl -i http://127.0.0.1:8910/` is not an HTTP page (it is a
WebSocket port), but from your PC the game can be pointed anywhere with
`--server=ws://188.245.20.53:8910` **only if** you also change `--bind=127.0.0.1`
to `--bind=*` in the service and open port 8910, which browsers will refuse from an
https page anyway. Simplest is to wait for the DNS records.
