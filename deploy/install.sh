#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
base=/var/lib/pi-deploy
install -d -m 700 "$base"
for tool in git docker ssh-keygen python3; do command -v "$tool" >/dev/null; done
install -m 755 pi-deploy /usr/local/sbin/pi-deploy
install -m 644 pi-deploy.{service,timer} /etc/systemd/system/
systemctl daemon-reload
if [[ ! -s "$base/known_hosts" ]]; then
    python3 -I - "$base" <<'PY'
import json,sys,urllib.request,pathlib
with urllib.request.urlopen('https://api.github.com/meta',timeout=20) as response:
    keys = [k for k in json.load(response)['ssh_keys'] if k.startswith('ssh-ed25519 ')]
if not keys:
    raise SystemExit('Missing GitHub host keys')
(pathlib.Path(sys.argv[1])/'known_hosts').write_text(''.join('github.com '+k+'\n' for k in keys))
PY
fi
for app in MealPlanner Expense-mindmap PI-dashboard; do
    install -d -m 700 "$base/$app"
    key="$base/$app/key"
    [[ -e "$key" ]] || ssh-keygen -q -t ed25519 -N '' -C "pi-server-$app" -f "$key"
    echo "https://github.com/kevanoovitch/$app/settings/keys"
    cat "$key.pub"
done
