#requires -Version 5.1
# Run on an internet-connected Windows machine (PowerShell 5.1 or 7+).
# Populates postgres\, nginx\, and mattermost\ subdirectories with all assets
# needed for the airgapped Ubuntu 26.04 (resolute) amd64 deployment.

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'   # massively speeds up Invoke-WebRequest
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Dir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
foreach ($sub in 'postgres','nginx','mattermost') {
    New-Item -ItemType Directory -Force -Path (Join-Path $Dir $sub) | Out-Null
}

# Versions (bump as needed)
$PgVersion           = '18.3-1.pgdg26.04+2'
$PgCommonVersion     = '290.pgdg26.04+1'
$NginxVersion        = '1.28.3-2ubuntu1'
$SslCertVersion      = '1.1.3ubuntu2'
$SysstatVersion      = '12.7.7-0ubuntu2'
$LibjsonPerlVersion  = '4.10000-1'
$Liburing2Version    = '2.14-1'
$MmVersion           = '11.6.1'

$Pgdg = 'https://apt.postgresql.org/pub/repos/apt/pool/main/p'
$Ubu  = 'http://archive.ubuntu.com/ubuntu/pool/main'

function Get-Asset($Uri, $OutFile) {
    Write-Host "Downloading $Uri"
    Invoke-WebRequest -Uri $Uri -OutFile $OutFile -UseBasicParsing
}

# PostgreSQL signing key (informational; dpkg install does not verify repo signatures)
Get-Asset "https://www.postgresql.org/media/keys/ACCC4CF8.asc" `
    (Join-Path $Dir 'postgres\pgdg-key.asc')

# PostgreSQL 18 packages from PGDG
foreach ($pkg in 'postgresql-18','postgresql-client-18','postgresql-18-jit','libpq5') {
    Get-Asset "$Pgdg/postgresql-18/${pkg}_${PgVersion}_amd64.deb" `
        (Join-Path $Dir "postgres\$pkg.deb")
}
foreach ($pkg in 'postgresql-common','postgresql-client-common') {
    Get-Asset "$Pgdg/postgresql-common/${pkg}_${PgCommonVersion}_all.deb" `
        (Join-Path $Dir "postgres\$pkg.deb")
}

# PostgreSQL runtime deps from Ubuntu archive
Get-Asset "$Ubu/s/ssl-cert/ssl-cert_${SslCertVersion}_all.deb" `
    (Join-Path $Dir 'postgres\ssl-cert.deb')
Get-Asset "$Ubu/s/sysstat/sysstat_${SysstatVersion}_amd64.deb" `
    (Join-Path $Dir 'postgres\sysstat.deb')
Get-Asset "$Ubu/libj/libjson-perl/libjson-perl_${LibjsonPerlVersion}_all.deb" `
    (Join-Path $Dir 'postgres\libjson-perl.deb')
Get-Asset "$Ubu/libu/liburing/liburing2_${Liburing2Version}_amd64.deb" `
    (Join-Path $Dir 'postgres\liburing2.deb')

# NGINX from Ubuntu archive
Get-Asset "$Ubu/n/nginx/nginx_${NginxVersion}_amd64.deb" `
    (Join-Path $Dir 'nginx\nginx.deb')
Get-Asset "$Ubu/n/nginx/nginx-common_${NginxVersion}_all.deb" `
    (Join-Path $Dir 'nginx\nginx-common.deb')

# Mattermost server tarball
Get-Asset "https://releases.mattermost.com/$MmVersion/mattermost-$MmVersion-linux-amd64.tar.gz" `
    (Join-Path $Dir 'mattermost\mattermost.tar.gz')

Write-Host "Done. Bundle ready at: $Dir"
Write-Host "Transfer each subdirectory (postgres\, nginx\, mattermost\) along with its setup.sh to the matching VM."
