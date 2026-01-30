# Part 2 Testing Script
# This script provides comprehensive testing commands for the Docker-in-Docker setup

Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "Part 2: Docker-in-Docker Testing Script" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""

# Test 1: Pre-build verification
Write-Host "Test 1: Pre-build File Verification" -ForegroundColor Yellow
Write-Host "Checking required files..." -ForegroundColor Gray

$requiredFiles = @(
    "Dockerfile",
    "entrypoint.sh",
    "deploy.sh",
    "k3d-config.yaml",
    ".dockerignore"
)

$requiredDirs = @(
    "wiki-service",
    "wiki-chart"
)

$allFilesPresent = $true

foreach ($file in $requiredFiles) {
    if (Test-Path $file) {
        Write-Host "  [OK] $file" -ForegroundColor Green
    } else {
        Write-Host "  [MISSING] $file" -ForegroundColor Red
        $allFilesPresent = $false
    }
}

foreach ($dir in $requiredDirs) {
    if (Test-Path $dir -PathType Container) {
        Write-Host "  [OK] $dir/" -ForegroundColor Green
    } else {
        Write-Host "  [MISSING] $dir/" -ForegroundColor Red
        $allFilesPresent = $false
    }
}

if (-not $allFilesPresent) {
    Write-Host "`nError: Some required files are missing!" -ForegroundColor Red
    exit 1
}

Write-Host "`nAll required files present!" -ForegroundColor Green
Write-Host ""

# Test 2: Docker availability
Write-Host "Test 2: Docker Daemon Check" -ForegroundColor Yellow
Write-Host "Checking Docker..." -ForegroundColor Gray

try {
    $dockerVersion = docker version --format '{{.Server.Version}}' 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  [OK] Docker is running (version: $dockerVersion)" -ForegroundColor Green
    } else {
        Write-Host "  [ERROR] Docker is not running" -ForegroundColor Red
        Write-Host "  Please start Docker Desktop and try again." -ForegroundColor Yellow
        exit 1
    }
} catch {
    Write-Host "  [ERROR] Docker is not available" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Test 3: Check for port conflicts
Write-Host "Test 3: Port Availability Check" -ForegroundColor Yellow
Write-Host "Checking if port 8080 is available..." -ForegroundColor Gray

$portInUse = Get-NetTCPConnection -LocalPort 8080 -ErrorAction SilentlyContinue
if ($portInUse) {
    Write-Host "  [WARNING] Port 8080 is already in use!" -ForegroundColor Yellow
    Write-Host "  You may need to use a different port: docker run -p 9090:8080 ..." -ForegroundColor Yellow
} else {
    Write-Host "  [OK] Port 8080 is available" -ForegroundColor Green
}

Write-Host ""

# Test 4: Check existing containers
Write-Host "Test 4: Existing Container Check" -ForegroundColor Yellow
Write-Host "Checking for existing wiki-cluster container..." -ForegroundColor Gray

$existingContainer = docker ps -a --filter "name=wiki-cluster" --format "{{.Names}}" 2>$null
if ($existingContainer -eq "wiki-cluster") {
    Write-Host "  [WARNING] Container 'wiki-cluster' already exists" -ForegroundColor Yellow
    Write-Host "  Run 'docker rm -f wiki-cluster' to remove it first" -ForegroundColor Yellow
} else {
    Write-Host "  [OK] No existing wiki-cluster container" -ForegroundColor Green
}

Write-Host ""

# Show next steps
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Build the Docker image:" -ForegroundColor White
Write-Host "   docker build -t wiki-cluster:latest ." -ForegroundColor Gray
Write-Host ""
Write-Host "2. Run the container:" -ForegroundColor White
Write-Host "   docker run --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Or run in detached mode:" -ForegroundColor White
Write-Host "   docker run -d --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest" -ForegroundColor Gray
Write-Host ""
Write-Host "4. Monitor logs:" -ForegroundColor White
Write-Host "   docker logs -f wiki-cluster" -ForegroundColor Gray
Write-Host ""
Write-Host "5. Test endpoints (after startup completes):" -ForegroundColor White
Write-Host "   curl http://localhost:8080/" -ForegroundColor Gray
Write-Host "   curl -X POST http://localhost:8080/users -H 'Content-Type: application/json' -d '{\"name\":\"Test\"}'" -ForegroundColor Gray
Write-Host ""
Write-Host "Expected startup time: 3-5 minutes" -ForegroundColor Yellow
Write-Host ""
