#!/bin/bash
# Run on an internet-connected machine.
# Populates postgres/, nginx/, and mattermost/ subdirectories with all assets
# needed for the airgapped Ubuntu 26.04 (resolute) amd64 deployment.
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$DIR/postgres" "$DIR/nginx" "$DIR/mattermost"

# Versions (bump as needed)
PG_VERSION="18.3-1.pgdg26.04+2"
PG_COMMON_VERSION="290.pgdg26.04+1"
NGINX_VERSION="1.28.3-2ubuntu1"
SSL_CERT_VERSION="1.1.3ubuntu2"
SYSSTAT_VERSION="12.7.7-0ubuntu2"
LIBJSON_PERL_VERSION="4.10000-1"
LIBURING2_VERSION="2.14-1"
MM_VERSION="11.6.1"

PGDG="https://apt.postgresql.org/pub/repos/apt/pool/main/p"
UBU="http://archive.ubuntu.com/ubuntu/pool/main"

# PostgreSQL signing key (informational; dpkg install does not verify repo signatures)
curl -fL "https://www.postgresql.org/media/keys/ACCC4CF8.asc" -o "$DIR/postgres/pgdg-key.asc"

# PostgreSQL 18 packages from PGDG
for pkg in postgresql-18 postgresql-client-18 postgresql-18-jit libpq5; do
    curl -fL "${PGDG}/postgresql-18/${pkg}_${PG_VERSION}_amd64.deb" \
        -o "$DIR/postgres/${pkg}.deb"
done
for pkg in postgresql-common postgresql-client-common; do
    curl -fL "${PGDG}/postgresql-common/${pkg}_${PG_COMMON_VERSION}_all.deb" \
        -o "$DIR/postgres/${pkg}.deb"
done

# PostgreSQL runtime deps from Ubuntu archive
curl -fL "${UBU}/s/ssl-cert/ssl-cert_${SSL_CERT_VERSION}_all.deb" \
    -o "$DIR/postgres/ssl-cert.deb"
curl -fL "${UBU}/s/sysstat/sysstat_${SYSSTAT_VERSION}_amd64.deb" \
    -o "$DIR/postgres/sysstat.deb"
curl -fL "${UBU}/libj/libjson-perl/libjson-perl_${LIBJSON_PERL_VERSION}_all.deb" \
    -o "$DIR/postgres/libjson-perl.deb"
curl -fL "${UBU}/libu/liburing/liburing2_${LIBURING2_VERSION}_amd64.deb" \
    -o "$DIR/postgres/liburing2.deb"

# NGINX from Ubuntu archive
curl -fL "${UBU}/n/nginx/nginx_${NGINX_VERSION}_amd64.deb" \
    -o "$DIR/nginx/nginx.deb"
curl -fL "${UBU}/n/nginx/nginx-common_${NGINX_VERSION}_all.deb" \
    -o "$DIR/nginx/nginx-common.deb"

# Mattermost server tarball
curl -fL "https://releases.mattermost.com/${MM_VERSION}/mattermost-${MM_VERSION}-linux-amd64.tar.gz" \
    -o "$DIR/mattermost/mattermost.tar.gz"

echo "Done. Bundle ready at: $DIR"
echo "Transfer each subdirectory (postgres/, nginx/, mattermost/) along with its setup.sh to the matching VM."
