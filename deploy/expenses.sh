#!/bin/bash
# First installation from sibling PC checkouts. Subsequent updates use pi-deploy.
set -euo pipefail
cd "$(dirname "$0")/.."
dashboard=$PWD
host=kevin@100.78.219.126
base=https://pi-server.tail585872.ts.net
cd ../Expense-mindmap
files=(app.py bubbles.js Dockerfile .dockerignore requirements.txt compose.yaml)
git diff --exit-code main -- "${files[@]}"
git -C "$dashboard" diff --exit-code main -- public/index.html
rev=$(git rev-parse main)
git push origin main
data=(data/savings-and-bills.json)
for name in savings bills; do
    if [[ -f data/$name-layout.json ]]; then data+=("data/$name-layout.json"); fi
done
for file in "${data[@]}"; do
    [[ -f $file && ! -L $file ]]
    python3 -m json.tool "$file" >/dev/null
done
# Only a new directory can receive files. A retry reuses the first upload.
tar -cf - "${files[@]}" "${data[@]}" | ssh "$host" '
    set -eu
    umask 077
    cd ~/apps
    if test -e expense-mindmap; then
        cat >/dev/null
        test "$(cat expense-mindmap/.bootstrap-revision)" = '"$rev"' ||
            { echo "Existing installation found. No files replaced."; exit 1; }
        echo "Reusing the original Pi upload"
    else
        stage=$(mktemp -d .expense-upload.XXXXXXXX)
        tar -xf - -C "$stage"
        echo '"$rev"' > "$stage/.bootstrap-revision"
        mv -Tn "$stage" expense-mindmap
        test ! -d "$stage"
    fi'
ssh -t "$host" 'set -eu
    cd ~/apps/expense-mindmap
    sudo -v
    state=/var/lib/pi-deploy/Expense-mindmap
    sudo test -f "$state/key"
    sudo env GIT_SSH_COMMAND="ssh -i $state/key -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/var/lib/pi-deploy/known_hosts" git ls-remote --exit-code git@github.com:kevanoovitch/Expense-mindmap.git refs/heads/main
    routes=$(sudo tailscale serve status)
    if echo "$routes" | grep -q ":9443"; then
        echo "$routes" | grep -A1 ":9443" | grep -Fq "proxy http://127.0.0.1:8501" ||
            { echo "Port 9443 is already assigned"; exit 1; }
    fi
    if ! sudo test -f "$state/enabled"; then
        printf "BIND_IP=127.0.0.1\nAPP_UID=%s\nAPP_GID=%s\n" "$(id -u)" "$(id -g)" > .env
        sudo docker compose up -d --build --wait --wait-timeout 120
        curl -fsS http://127.0.0.1:8501/_stcore/health
        echo
        sudo install -m 600 .bootstrap-revision "$state/deployed"
    fi
    if ! echo "$routes" | grep -q ":9443"; then
        sudo tailscale serve --bg --https=9443 http://127.0.0.1:8501
    fi
    sudo touch "$state/enabled" /var/lib/pi-deploy/PI-dashboard/enabled
    sudo systemctl enable --now pi-deploy.timer
    sudo docker compose ps
    sudo tailscale serve status'
curl -fsS --retry 5 --retry-all-errors --max-time 12 "$base:9443/_stcore/health"
echo
git -C "$dashboard" push origin main
ssh -t "$host" 'sudo systemctl start pi-deploy.service || { sudo journalctl -u pi-deploy.service -n 25 --no-pager; exit 1; }'
curl -fsS "$base/" | grep -Fq "$base:9443/"
echo "Dashboard link and app health verified at $base:9443/"
