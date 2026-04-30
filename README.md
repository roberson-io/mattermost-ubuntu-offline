# mattermost-ubuntu-offline

Airgapped Mattermost deployment scripts for **Ubuntu 26.04 LTS (Resolute Raccoon)** on **amd64**.

Deploys a three-VM Mattermost stack:

| VM | Role |
|---|---|
| `postgresql-minimal` | PostgreSQL 18 database |
| `mattermost-minimal` | Mattermost Server v11.6.1 |
| `nginx-minimal` | NGINX reverse proxy |

## Layout

```
mattermost-ubuntu-offline/
├── fetch-assets.sh        # bash:       download bundle on a connected machine
├── fetch-assets.ps1       # PowerShell: download bundle on a connected machine
├── postgres/setup.sh      # run on the PostgreSQL VM
├── nginx/setup.sh         # run on the NGINX VM
└── mattermost/setup.sh    # run on the Mattermost VM
```

## Usage

### 1. On a connected machine — fetch the bundle

```bash
./fetch-assets.sh           # Linux / macOS
```

```powershell
.\fetch-assets.ps1          # Windows (PowerShell 5.1+)
```

This downloads ~700 MB of `.deb` packages and the Mattermost server tarball into `postgres/`, `nginx/`, and `mattermost/`.

### 2. Transfer to the airgapped VMs

Copy each subdirectory (with its `setup.sh`) to the matching VM. For example:

```bash
scp -r postgres/   user@postgresql-minimal:~/
scp -r nginx/      user@nginx-minimal:~/
scp -r mattermost/ user@mattermost-minimal:~/
```

### 3. On each VM — edit variables and run

Each `setup.sh` has a small block of variables at the top (passwords, hostnames, site URL). **Edit those before running.** Make sure `DB_PASSWORD` matches between `postgres/setup.sh` and `mattermost/setup.sh`.

Run order:

```bash
# On postgresql-minimal
./postgres/setup.sh

# On mattermost-minimal
./mattermost/setup.sh

# On nginx-minimal
./nginx/setup.sh
```

After all three complete, browse to your `SITE_URL` and create the first admin account.

## Updating versions

Package versions are pinned at the top of `fetch-assets.sh` (and `.ps1`). To pull newer point releases, bump the version constants:

- `PG_VERSION` / `PG_COMMON_VERSION` — see [apt.postgresql.org/pub/repos/apt/pool/main/p/postgresql-18/](https://apt.postgresql.org/pub/repos/apt/pool/main/p/postgresql-18/)
- `NGINX_VERSION` — see [archive.ubuntu.com/ubuntu/pool/main/n/nginx/](http://archive.ubuntu.com/ubuntu/pool/main/n/nginx/)
- `MM_VERSION` — see [mattermost.com/download/](https://mattermost.com/download/)

## Notes

- The scripts use `dpkg -i` against bundled `.debs`, so no internet is needed during install. If `dpkg` reports a missing transitive dependency on the customer's particular VM image (e.g. `libicu78`, `libgssapi-krb5-2`), grab the matching `.deb` from `http://archive.ubuntu.com/ubuntu/pool/main/...` and add it to `postgres/`.
- The PostgreSQL `pg_hba.conf` rule added by `postgres/setup.sh` allows `mmuser` connections from any host (`0.0.0.0/0` and `::/0`). For production, tighten this to the Mattermost VM's IP/CIDR.
- The NGINX config is HTTP-only by default. For TLS termination, follow the [Mattermost NGINX proxy guide](https://docs.mattermost.com/deployment-guide/server/setup-nginx-proxy.html) and bring your own certs (or set up Certbot — note that Certbot itself needs internet access at the time of cert issuance).
