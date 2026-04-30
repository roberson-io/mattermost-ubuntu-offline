#!/bin/bash
# Run on: mattermost-minimal (airgapped Ubuntu 26.04 amd64)
# Expects mattermost.tar.gz alongside this script.
set -e

ASSETS="$(cd "$(dirname "$0")" && pwd)"
DB_HOST="postgresql-minimal.orb.local"     # Change to PostgreSQL VM hostname or IP
DB_PASSWORD="mmuser-password"               # Must match postgres/setup.sh
SITE_URL="http://nginx-minimal.orb.local"  # Change to your NGINX VM URL

# Extract Mattermost from local tarball
cd /tmp
tar -xzf "$ASSETS/mattermost.tar.gz"
sudo mv mattermost /opt
sudo mkdir -p /opt/mattermost/data

# Create mattermost user and set ownership
sudo useradd --system --user-group mattermost 2>/dev/null || true
sudo chown -R mattermost:mattermost /opt/mattermost
sudo chmod -R g+w /opt/mattermost

# Configure database connection and site URL
sudo cp /opt/mattermost/config/config.json /opt/mattermost/config/config.defaults.json
sudo python3 << PYEOF
import json
path = '/opt/mattermost/config/config.json'
with open(path) as f:
    c = json.load(f)
c['SqlSettings']['DriverName'] = 'postgres'
c['SqlSettings']['DataSource'] = 'postgres://mmuser:${DB_PASSWORD}@${DB_HOST}:5432/mattermost?sslmode=disable&connect_timeout=10'
c['ServiceSettings']['SiteURL'] = '${SITE_URL}'
with open(path, 'w') as f:
    json.dump(c, f, indent=2)
PYEOF
sudo chown mattermost:mattermost /opt/mattermost/config/config.json

# Create systemd unit file
sudo tee /lib/systemd/system/mattermost.service > /dev/null << 'UNIT'
[Unit]
Description=Mattermost
After=network.target

[Service]
Type=notify
ExecStart=/opt/mattermost/bin/mattermost
TimeoutStartSec=3600
KillMode=mixed
Restart=always
RestartSec=10
WorkingDirectory=/opt/mattermost
User=mattermost
Group=mattermost
LimitNOFILE=49152

[Install]
WantedBy=multi-user.target
UNIT

sudo systemctl daemon-reload
sudo systemctl enable --now mattermost
echo "Done. Verify: curl http://localhost:8065"
