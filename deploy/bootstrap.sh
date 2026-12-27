#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
host=kevin@100.78.219.126
ssh "$host" 'command -v git && mkdir -p -m 700 ~/apps/pi-deploy'
tar -cf - pi-deploy pi-deploy.timer pi-deploy.service install.sh |
    ssh "$host" 'tar -xf - -C ~/apps/pi-deploy'
ssh -t "$host" 'sudo bash ~/apps/pi-deploy/install.sh'
