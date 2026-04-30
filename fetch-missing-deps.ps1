#requires -Version 5.1
# Run on an internet-connected Windows machine (PowerShell 5.1 or 7+).
# Fetches the two transitive PostgreSQL deps that older bundles missed:
#   - libjson-perl  (required by postgresql-common)
#   - liburing2     (required by postgresql-18)
# Drops them in postgres\ next to this script. scp the directory to the
# postgres VM, then on the VM run:
#   sudo dpkg -i libjson-perl.deb liburing2.deb
#   sudo dpkg --configure -a

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Dir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
New-Item -ItemType Directory -Force -Path (Join-Path $Dir 'postgres') | Out-Null

$LibjsonPerlVersion = '4.10000-1'
$Liburing2Version   = '2.14-1'

$Ubu = 'http://archive.ubuntu.com/ubuntu/pool/main'

function Get-Asset($Uri, $OutFile) {
    Write-Host "Downloading $Uri"
    Invoke-WebRequest -Uri $Uri -OutFile $OutFile -UseBasicParsing
}

Get-Asset "$Ubu/libj/libjson-perl/libjson-perl_${LibjsonPerlVersion}_all.deb" `
    (Join-Path $Dir 'postgres\libjson-perl.deb')
Get-Asset "$Ubu/libu/liburing/liburing2_${Liburing2Version}_amd64.deb" `
    (Join-Path $Dir 'postgres\liburing2.deb')

Write-Host "Done. Two .debs written to: $(Join-Path $Dir 'postgres')"
