#!/bin/bash
# Run on: postgresql-minimal (airgapped Ubuntu 26.04 amd64)
# Expects all .deb files alongside this script.
set -e

ASSETS="$(cd "$(dirname "$0")" && pwd)"
MM_DB_PASSWORD="mmuser-password"   # Change before running

# Install PostgreSQL 18 from local .debs (dpkg orders them automatically)
sudo dpkg -i \
    "$ASSETS/libpq5.deb" \
    "$ASSETS/libjson-perl.deb" \
    "$ASSETS/liburing2.deb" \
    "$ASSETS/ssl-cert.deb" \
    "$ASSETS/sysstat.deb" \
    "$ASSETS/postgresql-client-common.deb" \
    "$ASSETS/postgresql-common.deb" \
    "$ASSETS/postgresql-client-18.deb" \
    "$ASSETS/postgresql-18-jit.deb" \
    "$ASSETS/postgresql-18.deb"

# Create the Mattermost database and user
sudo -u postgres psql << SQL
CREATE DATABASE mattermost WITH ENCODING 'UTF8' LC_COLLATE='en_US.UTF-8' LC_CTYPE='en_US.UTF-8' TEMPLATE=template0;
CREATE USER mmuser WITH PASSWORD '${MM_DB_PASSWORD}';
GRANT ALL PRIVILEGES ON DATABASE mattermost TO mmuser;
ALTER DATABASE mattermost OWNER TO mmuser;
ALTER SCHEMA public OWNER TO mmuser;
GRANT USAGE, CREATE ON SCHEMA public TO mmuser;
SQL

# Allow remote connections from any host (restrict further in production)
sudo sed -i "s/#listen_addresses = 'localhost'/listen_addresses = '*'/" /etc/postgresql/18/main/postgresql.conf
sudo tee -a /etc/postgresql/18/main/pg_hba.conf > /dev/null << 'HBA'
host  mattermost  mmuser  0.0.0.0/0  md5
host  mattermost  mmuser  ::/0       md5
HBA

sudo systemctl restart postgresql

echo "Done. Connection string for the Mattermost VM:"
echo "  postgres://mmuser:${MM_DB_PASSWORD}@$(hostname -I | awk '{print $1}'):5432/mattermost?sslmode=disable&connect_timeout=10"
