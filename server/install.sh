#!/usr/bin/env bash
# Set up the Draft Quadrint web server on a Linux machine with systemd
# (Debian, Ubuntu, Fedora, Rocky, Alma, CentOS, openSUSE, Arch...): Caddy for the
# web game, Godot for the lobby, and a timer that deploys new builds from GitHub.
#
#   sudo bash install.sh [domain]          (domain defaults to play.quadri.games)
#
# Run it from a folder holding this server/ folder's files. Safe to run again; only
# needed again when those files change. It does not use the distribution's Caddy
# package: it downloads Caddy's own binary, so it works the same everywhere.
set -euo pipefail

DOMAIN="${1:-play.quadri.games}"
GODOT_VERSION="4.7.2-stable"
HERE="$(cd "$(dirname "$0")" && pwd)"

[ "$(id -u)" -eq 0 ] || { echo "run with sudo (or as root)"; exit 1; }
command -v systemctl >/dev/null || { echo "this needs systemd (systemctl not found)"; exit 1; }

case "$(uname -m)" in
  x86_64)  GODOT_ZIP="Godot_v${GODOT_VERSION}_linux.x86_64.zip"; CADDY_ARCH="amd64" ;;
  aarch64) GODOT_ZIP="Godot_v${GODOT_VERSION}_linux.arm64.zip";  CADDY_ARCH="arm64" ;;
  *) echo "unsupported CPU $(uname -m)"; exit 1 ;;
esac

echo "== tools (curl, unzip, tar)"
need=""
for tool in curl unzip tar; do command -v "$tool" >/dev/null || need="$need $tool"; done
if [ -n "$need" ]; then
  echo "installing:$need"
  if   command -v apt-get >/dev/null; then apt-get update -qq && apt-get install -y -qq $need
  elif command -v dnf     >/dev/null; then dnf install -y -q $need
  elif command -v yum     >/dev/null; then yum install -y -q $need
  elif command -v zypper  >/dev/null; then zypper --non-interactive install $need
  elif command -v pacman  >/dev/null; then pacman -Sy --noconfirm $need
  else echo "no known package manager: install$need by hand and run this again"; exit 1
  fi
fi

echo "== users and folders"
NOLOGIN="$(command -v nologin || echo /bin/false)"
id draft >/dev/null 2>&1 || useradd --system --home-dir /var/lib/draft --create-home --shell "$NOLOGIN" draft
id caddy >/dev/null 2>&1 || useradd --system --home-dir /var/lib/caddy --create-home --shell "$NOLOGIN" caddy
mkdir -p /opt/draft /etc/caddy /var/lib/caddy /var/lib/draft
chown draft:draft /opt/draft /var/lib/draft
chown caddy:caddy /var/lib/caddy

echo "== Caddy (official binary)"
if [ ! -x /usr/local/bin/caddy ]; then
  curl -fL -o /usr/local/bin/caddy "https://caddyserver.com/api/download?os=linux&arch=${CADDY_ARCH}"
  chmod 755 /usr/local/bin/caddy
fi
/usr/local/bin/caddy version

echo "== Godot $GODOT_VERSION (headless, no editor needed)"
if [ ! -x /opt/draft/godot ]; then
  TMP="$(mktemp -d)"
  curl -fL -o "$TMP/godot.zip" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/${GODOT_ZIP}"
  unzip -q -o "$TMP/godot.zip" -d "$TMP"
  install -m 755 "$TMP"/Godot_v*linux* /opt/draft/godot
  rm -rf "$TMP"
fi

echo "== folders for the builds"
mkdir -p /opt/draft/server /srv/draft/releases
chmod 755 /srv/draft /srv/draft/releases
install -m 755 "$HERE/update.sh" /opt/draft/update.sh

echo "== services"
install -m 644 "$HERE/draft-lobby.service" /etc/systemd/system/draft-lobby.service
sed "s/play\.quadri\.games/${DOMAIN}/g" "$HERE/Caddyfile" > /etc/caddy/Caddyfile.new
# a bad file must not take the running site down
/usr/local/bin/caddy validate --adapter caddyfile --config /etc/caddy/Caddyfile.new
mv /etc/caddy/Caddyfile.new /etc/caddy/Caddyfile
install -m 644 "$HERE/draft-update.service" "$HERE/draft-update.timer" /etc/systemd/system/
cat > /etc/systemd/system/caddy.service <<'UNIT'
[Unit]
Description=Caddy (TLS and the public port for the lobby server)
After=network-online.target
Wants=network-online.target

[Service]
User=caddy
Group=caddy
Environment=HOME=/var/lib/caddy
ExecStart=/usr/local/bin/caddy run --environ --config /etc/caddy/Caddyfile
ExecReload=/usr/local/bin/caddy reload --config /etc/caddy/Caddyfile
Restart=on-failure
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable draft-lobby caddy >/dev/null 2>&1
systemctl restart draft-lobby
systemctl restart caddy

echo "== the newest build"
systemctl enable --now draft-update.timer >/dev/null 2>&1
/opt/draft/update.sh || echo "update failed; the timer will try again"
[ -e /srv/draft/current ] || echo "nothing deployed yet: push to GitHub and wait for the 'web' workflow"

echo "== firewall (only if one is running)"
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 22/tcp >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
  echo "ufw: opened 22, 80, 443"
fi
if command -v firewall-cmd >/dev/null && systemctl is-active --quiet firewalld; then
  firewall-cmd --permanent --add-service=ssh --add-service=http --add-service=https >/dev/null
  firewall-cmd --reload >/dev/null
  echo "firewalld: opened ssh, http, https"
fi

sleep 3
echo
systemctl --no-pager --lines=4 status draft-lobby || true
echo
systemctl --no-pager --lines=4 status caddy || true
echo
echo "Done. Open https://${DOMAIN}/"
echo "Logs:  journalctl -u draft-lobby -f      journalctl -u caddy -f      journalctl -u draft-update"
