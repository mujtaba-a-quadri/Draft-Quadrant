#!/usr/bin/env bash
# Fetch the newest build from GitHub and put it live, if it is newer than what is
# running. draft-update.timer runs this every two minutes; install.sh puts it in
# /opt/draft. The download is public, so the server holds no GitHub key.
set -euo pipefail

REPO="${DRAFT_REPO:-mujtaba-a-quadri/Draft-Quadrant}"
BASE="https://github.com/${REPO}/releases/download/web-latest"
SITE=/srv/draft

new="$(curl -fsSL --max-time 30 "$BASE/build.txt")" || { echo "no build to fetch"; exit 0; }
[[ "$new" =~ ^[0-9a-f]{12}$ ]] || { echo "unexpected build id"; exit 1; }
[ "$new" != "$(cat "$SITE/deployed" 2>/dev/null || true)" ] || exit 0

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --max-time 600 -o "$tmp/site.tar.gz" "$BASE/site.tar.gz"
mkdir "$tmp/x"
tar -xzf "$tmp/site.tar.gz" -C "$tmp/x" --no-same-owner
# a release caught between its two uploads: try again next time
[ "$(cat "$tmp/x/build.txt")" = "$new" ] || { echo "release is still uploading"; exit 0; }
[ -s "$tmp/x/web/index.html" ] && [ -f "$tmp/x/server/server_main.gd" ] || { echo "build is incomplete"; exit 1; }

echo "deploying $new"
mkdir -p "$SITE/releases"
rm -rf "$SITE/releases/$new"
cp -r "$tmp/x/web" "$SITE/releases/$new"
chmod -R a+rX "$SITE"

systemctl stop draft-lobby
rm -rf /opt/draft/server
cp -r "$tmp/x/server" /opt/draft/server
chown -R draft:draft /opt/draft/server
# builds the class cache the scripts need
runuser -u draft -- env HOME=/var/lib/draft /opt/draft/godot --headless --path /opt/draft/server --import >/dev/null 2>&1 || true
echo "BUILD=$new" > /opt/draft/build.env

# the game and the lobby change over together, so their build ids agree
ln -sfn "$SITE/releases/$new" "$SITE/current.new"
mv -T "$SITE/current.new" "$SITE/current"
systemctl start draft-lobby
echo "$new" > "$SITE/deployed"

# keep the three newest builds
ls -1dt "$SITE"/releases/* | tail -n +4 | xargs -r rm -rf
