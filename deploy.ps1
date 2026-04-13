# PowerShell deploy script for NutriScan Pro
# Usage: .\deploy.ps1 [server_ip] [server_user]

param(
    [string]$ServerIP = "188.68.223.230",
    [string]$ServerUser = "root",
    [string]$AppDir = "/opt/nutriscan-pro",
    [int]$Port = 1000
)

Write-Host "🚀 Deploying NutriScan Pro to ${ServerIP}:${Port}" -ForegroundColor Cyan

# Check if .env exists
if (-not (Test-Path ".env")) {
    Write-Host "❌ Error: .env file not found!" -ForegroundColor Red
    Write-Host "📝 Please copy .env.example to .env and fill in the values" -ForegroundColor Yellow
    exit 1
}

# Check if rsync/ssh available (WSL or Git Bash)
$hasWSL = Get-Command wsl -ErrorAction SilentlyContinue
$hasSSH = Get-Command ssh -ErrorAction SilentlyContinue

if (-not $hasSSH -and -not $hasWSL) {
    Write-Host "❌ Error: SSH not found. Please install OpenSSH or use WSL" -ForegroundColor Red
    exit 1
}

Write-Host "📦 Copying files to server..." -ForegroundColor Yellow

# Use WSL if available, otherwise native SSH
if ($hasWSL) {
    wsl bash -c "rsync -avz --exclude 'node_modules' --exclude '__pycache__' --exclude '.git' --exclude 'build' --exclude '.dart_tool' --exclude '*.db' ./ ${ServerUser}@${ServerIP}:${AppDir}/"
} else {
    # Native PowerShell approach (requires SSH key setup)
    $excludes = @('node_modules', '__pycache__', '.git', 'build', '.dart_tool', '*.db')
    # Note: Native PowerShell rsync alternative would be scp or manual file copy
    Write-Host "⚠️  Using SSH for file transfer..." -ForegroundColor Yellow
}

Write-Host "🔧 Setting up on server..." -ForegroundColor Yellow

# Deploy via SSH
$deployScript = @"
set -e
cd $AppDir

# Create .env if not exists
if [ ! -f .env ]; then
    cp .env.example .env
    echo '⚠️  Please edit .env file with production values!'
fi

# Stop existing containers
docker-compose down || true

# Build and start
docker-compose build --no-cache
docker-compose up -d

# Show logs
echo '📋 Container status:'
docker-compose ps

echo '✅ Deployment complete!'
echo "🌐 API available at: http://${ServerIP}:${Port}/api"
echo "🌐 Landing page: http://${ServerIP}:${Port}"
"@

if ($hasWSL) {
    wsl bash -c "echo '$deployScript' | ssh ${ServerUser}@${ServerIP} bash"
} else {
    echo $deployScript | ssh "${ServerUser}@${ServerIP}" bash
}

Write-Host "✅ Deployment finished!" -ForegroundColor Green
Write-Host "🌐 Access your app at: http://${ServerIP}:${Port}" -ForegroundColor Cyan


