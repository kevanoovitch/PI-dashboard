# Pi Dashboard

A private static launcher for pi-server. Serve only public/ so repository files stay private.
MealPlanner uses a separate HTTPS origin on port 8443 to keep its root-relative API routes working.

From the PC in this directory, deploy to a new folder once.

```bash
ssh kevin@100.78.219.126 'mkdir ~/apps/pi-dashboard' &&
scp -r public setup.sh kevin@100.78.219.126:apps/pi-dashboard/ &&
ssh -t kevin@100.78.219.126 'bash ~/apps/pi-dashboard/setup.sh'
```

The script expects the original MealPlanner .env and no existing Serve routes.
It briefly recreates the container on loopback with the same Docker volume.
Follow any Tailscale HTTPS enablement prompt. Allow only intended users on TCP 443 and 8443.
Check the host printed by Serve matches the link in public/index.html.
Test both pages on cellular with Tailscale active and again after reboot.
For later page updates copy public/index.html into the same public folder.

## Rollback on the Pi

Remove only the routes created by this installation. If setup stopped early, skip any missing routes.

```bash
sudo tailscale serve --https=443 off
sudo tailscale serve --https=8443 off
cd ~/apps/mealplanner
cp .env.before-serve .env
sudo docker compose up -d --no-build
```

## Repository names

The original local checkout moved to ~/repos/DepartureBoard. Its remote still uses the original GitHub name.
After renaming the original GitHub repository to DepartureBoard, run these before reusing the old name.

```bash
cd ~/repos/DepartureBoard
git remote set-url origin git@github.com:kevanoovitch/DepartureBoard.git
sed -i 's|kevanoovitch/PI-dashboard|kevanoovitch/DepartureBoard|g' package.json
git remote -v
```

Recreate the Python virtual environment with uv sync if existing scripts point to the old directory.
The new dashboard has no remote. Use a separate empty private repository for it.

## Automatic deployments

See [deployment instructions](deploy/README.md) for the one-time Pi setup and rollback.
