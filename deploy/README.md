# Deploy from GitHub main

The Pi fetches over outbound SSH every two minutes after the last run finishes.
Several pushes can become one deployment of the newest revision. Only trusted
changes should reach main. A push can run code with access to production data.
Keep account access restricted and review changes before merging.

## Setup

1. Confirm the original GitHub repository was renamed to DepartureBoard before
   creating an empty private PI-dashboard under kevanoovitch. From the PC dashboard checkout:

   ~~~sh
   git add README.md public setup.sh deploy
   git commit -m "Add Pi launcher and deployment service"
   git remote add origin git@github.com:kevanoovitch/PI-dashboard.git
   git push -u origin main
   ~~~

2. Review and push the MealPlanner SQLite upgrade and Expense-mindmap Docker files
   on their respective main branches. Check staged changes for private files.
   Keep the existing services running. Check data backups before the first rollout.
3. On the PC run `bash deploy/bootstrap.sh` from PI-dashboard. Requires Git,
   Python 3, OpenSSH and Docker Compose on the Pi. If Git is missing, install
   it on the Pi with `sudo apt install git`. This installs the systemd units
   and generates three SSH key pairs on the Pi. No app is enabled yet.
4. At each printed repository settings URL add its matching public key as
   a deploy key called pi-server. Leave write access unchecked.
5. On the Pi enable only apps that are ready. Start with the dashboard.

   ~~~sh
   sudo touch /var/lib/pi-deploy/PI-dashboard/enabled
   sudo systemctl start pi-deploy.service
   sudo journalctl -u pi-deploy.service -n 40 --no-pager
   sudo systemctl enable --now pi-deploy.timer
   ~~~

   Then enable the live Compose services individually as ready.

   ~~~sh
   sudo touch /var/lib/pi-deploy/MealPlanner/enabled
   sudo touch /var/lib/pi-deploy/Expense-mindmap/enabled
   ~~~

## Operation

Use normal Git commits and push main from the PC. Inspect progress with
`sudo journalctl -fu pi-deploy.service`. The timer runs one build at a time.
Each app has its own deployed commit in /var/lib/pi-deploy/APP/deployed.
A failed revision waits 30 minutes before another build. A new commit bypasses
the delay. Check logs if a service is stopped, missing or unhealthy.

MealPlanner and Expense-mindmap require one existing running Compose container
each, named by service label mealplanner and expenses respectively. Docker builds
from the pushed Dockerfile. The existing Pi Compose file, environment, paths,
project name and ports stay in use. Changes to Compose, this deployer, timers,
secrets and Tailscale settings require manual review and installation. The existing
Pi source directories are not updated. Do not rebuild from those old copies.
Only public/ is published for the dashboard. The previous directory is retained
next to it. Re-run bootstrap.sh to update the deployment tools.

## Recovery

Disable polling with `sudo systemctl disable --now pi-deploy.timer`.
An in-progress build can still finish. For a single app remove only its enabled
marker. Failed builds leave the current image running. If a replacement fails
its health check the service attempts to restore the previous image.
Image rollback cannot undo SQLite migrations or file changes. Restore from
a pre-deployment backup when necessary. Revert faulty changes with git revert,
push the new commit and start the timer again. Avoid force pushes.
