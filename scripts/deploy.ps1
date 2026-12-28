# Local build + deploy script (no build runs on the server)
param(
    [string]$ServerHost = "37.60.224.71",
    [string]$ServerUser = "root",
    [string]$ServerPath = "/home/studiobuilder.ak23studiokits.com/public_html",
    [string]$SshKey = "$env:USERPROFILE\.ssh\id_ed25519_ak23",
    [int]$ServerPort = 22
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $ProjectRoot

try {
    Write-Host "==> 1. Building frontend locally..." -ForegroundColor Cyan
    if (-not (Test-Path "node_modules")) {
        npm ci --legacy-peer-deps
    }
    $env:VITE_API_BASE_URL = "https://studiobuilder.ak23studiokits.com/backend/api"
    npm run build

    Write-Host "==> 2. Staging clean deploy bundle..." -ForegroundColor Cyan
    $StageDir = Join-Path $ProjectRoot ".deploy_tmp"
    if (Test-Path $StageDir) { Remove-Item -Recurse -Force $StageDir }
    New-Item -ItemType Directory -Path (Join-Path $StageDir "backend") | Out-Null

    Copy-Item -Recurse -Force "dist\*" $StageDir
    Copy-Item -Recurse -Force "backend\api" (Join-Path $StageDir "backend\api")
    Copy-Item -Recurse -Force "backend\admin" (Join-Path $StageDir "backend\admin")
    Copy-Item -Force "backend\config.php" (Join-Path $StageDir "backend\config.php")

    $Archive = Join-Path $ProjectRoot ".deploy_bundle.tar.gz"
    if (Test-Path $Archive) { Remove-Item -Force $Archive }
    tar -czf $Archive -C $StageDir .

    Write-Host "==> 3. Uploading bundle to $ServerUser@$ServerHost..." -ForegroundColor Cyan
    scp -i $SshKey -P $ServerPort $Archive "${ServerUser}@${ServerHost}:/tmp/buildstudio_deploy.tar.gz"

    Write-Host "==> 4. Extracting cleanly on server (preserving config.local.php & uploads/)..." -ForegroundColor Cyan
    $RemoteCmd = @"
set -e
# Remove old hashed frontend assets before extracting new ones
rm -rf '${ServerPath}/assets'
# Extract new frontend + runtime backend (does not touch config.local.php or uploads/)
tar -xzf /tmp/buildstudio_deploy.tar.gz -C '${ServerPath}'
rm -f /tmp/buildstudio_deploy.tar.gz
# Ensure uploads exists and ownership is correct for OpenLiteSpeed
mkdir -p '${ServerPath}/backend/uploads'
chown -R studi6862:studi6862 '${ServerPath}'
chmod -R 755 '${ServerPath}/backend/uploads'
echo "DEPLOY_OK"
"@
    ssh -i $SshKey -p $ServerPort "${ServerUser}@${ServerHost}" $RemoteCmd

    Write-Host "==> 5. Cleaning local temp files..." -ForegroundColor Cyan
    Remove-Item -Recurse -Force $StageDir
    Remove-Item -Force $Archive

    Write-Host "==> Done! Live site updated at https://studiobuilder.ak23studiokits.com" -ForegroundColor Green
}
finally {
    Pop-Location
}

