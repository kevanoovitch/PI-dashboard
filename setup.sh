#!/bin/bash
set -euo pipefail
cd "$HOME/apps/mealplanner"
test -f "$HOME/apps/pi-dashboard/public/index.html"
if ! grep -Fxq 'MEALPLANNER_BIND=100.78.219.126' .env; then
    grep -Fxq 'MEALPLANNER_BIND=127.0.0.1' .env &&
        grep -Fxq 'MEALPLANNER_BIND=100.78.219.126' .env.before-serve || {
            echo "Unexpected MealPlanner binding or missing backup" >&2
            exit 1
        }
fi
sudo tailscale serve status --json | python3 -c '
import json,sys
config=json.load(sys.stdin) or {}
if any(config.values()): sys.exit("Existing Serve configuration found. Review sudo tailscale serve status first.")'
if [[ ! -e .env.before-serve ]]; then cp .env .env.before-serve; fi
sed -i 's/^MEALPLANNER_BIND=100.78.219.126$/MEALPLANNER_BIND=127.0.0.1/' .env
sudo docker compose up -d --no-build
echo "Waiting for MealPlanner..."
if ! curl --retry 15 --retry-all-errors --retry-delay 2 --max-time 5 \
    -fsS -o /dev/null http://127.0.0.1:8080/api/planner-state; then
    echo "MealPlanner did not become ready. Serve was not changed." >&2
    sudo docker compose ps
    sudo docker compose logs --tail 40
    exit 1
fi
sudo tailscale serve --bg --https=8443 http://127.0.0.1:8080
sudo tailscale serve --bg --https=443 "$HOME/apps/pi-dashboard/public"
sudo tailscale serve status
