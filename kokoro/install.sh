#!/bin/sh
# Installs the Kokoro voice server on a fresh Debian 13 machine or container. Run as root, beside server.py.
set -eu
HERE=$(dirname "$(readlink -f "$0")")
BASE=https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.1
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -yq --no-install-recommends python3-venv curl ca-certificates
mkdir -p /opt/kokoro
cd /opt/kokoro
[ -x venv/bin/python ] || python3 -m venv venv
venv/bin/pip install -q --no-cache-dir kokoro-onnx==0.6.1 soundfile
fetch() {   # file, name upstream, sha256
    echo "$3  $1" | sha256sum -c --status 2>/dev/null && return
    curl -fL --retry 3 -sS -o "$1.part" "$BASE/$2"
    echo "$3  $1.part" | sha256sum -c --quiet
    mv "$1.part" "$1"
}
fetch kokoro.onnx kokoro-v1.0.onnx beb0d1848dee9a49da392cc3df26958d46cfa35d321edf434f52949153f0df3a
fetch voices.bin voices-v1.0.bin bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d
install -m 644 "$HERE/server.py" server.py
cat > /etc/systemd/system/kokoro.service <<'U'
[Unit]
Description=Kokoro voice server
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/opt/kokoro/venv/bin/python /opt/kokoro/server.py
DynamicUser=yes
ProtectSystem=strict
ProtectHome=yes
NoNewPrivileges=yes
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload
systemctl enable -q kokoro
systemctl restart kokoro
echo "Kokoro is up on port 8880"
