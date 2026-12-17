param(
    [string]$BindHost = "127.0.0.1",
    [int]$Port = 8001,
    [switch]$NoBrowser
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ProjectRoot

$PidFile = Join-Path $ProjectRoot "storage\logs\gateway-pids.json"
$LogDir  = Join-Path $ProjectRoot "storage\logs"

# Ensure XAMPP PHP is in PATH if not already present
if (-not (Get-Command php -ErrorAction SilentlyContinue)) {
    if (Test-Path "C:\xampp\php\php.exe") {
        $env:PATH = "C:\xampp\php;" + $env:PATH
    } else {
        Write-Error "PHP executable not found in PATH or C:\xampp\php\php.exe."
        exit 1
    }
}

$PhpExe = (Get-Command php).Source
Write-Host "[1/5] Using PHP: $PhpExe" -ForegroundColor Cyan

# Check database connectivity
Write-Host "[2/5] Checking database connectivity..." -ForegroundColor Cyan
$dbCheck = & $PhpExe artisan tinker --execute="DB::connection()->getPdo(); echo 'DB_OK';" 2>&1
if ($dbCheck -notmatch "DB_OK") {
    Write-Error "Database connection failed. Ensure MySQL/MariaDB is running and .env is configured.`n$dbCheck"
    exit 1
}
Write-Host "      Database connected (upi_gateway_local)." -ForegroundColor Green

# Verify installation status
Write-Host "[3/5] Verifying installation status..." -ForegroundColor Cyan
$instCheck = & $PhpExe artisan tinker --execute="echo app(\App\Support\InstallationManager::class)->isInstalled() ? 'INSTALLED' : 'NOT_INSTALLED';" 2>&1
if ($instCheck -notmatch "INSTALLED") {
    Write-Warning "Application is not marked installed yet. Open http://${BindHost}:${Port}/install after startup."
} else {
    Write-Host "      Installation verified and locked." -ForegroundColor Green
}

# Prevent duplicate processes from a previous START_GATEWAY.ps1 run
if (Test-Path $PidFile) {
    $existing = Get-Content $PidFile -Raw | ConvertFrom-Json
    $stillRunning = @()
    foreach ($entry in $existing.PSObject.Properties) {
        $procId = [int]$entry.Value
        $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
        if ($proc -and $proc.ProcessName -eq "php") {
            $stillRunning += "$($entry.Name) (PID $procId)"
        }
    }
    if ($stillRunning.Count -gt 0) {
        Write-Error "Gateway processes are already running: $($stillRunning -join ', '). Run .\STOP_GATEWAY.ps1 first."
        exit 1
    }
    Remove-Item $PidFile -Force -ErrorAction SilentlyContinue
}

# Detect port conflicts
Write-Host "[4/5] Checking port $Port availability..." -ForegroundColor Cyan
$portInUse = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($portInUse) {
    $ownerPid = $portInUse[0].OwningProcess
    Write-Error "Port $Port is already in use by PID $ownerPid. Stop that process or run with -Port <other_port>."
    exit 1
}

# Start Server, Queue Worker, and Scheduler
Write-Host "[5/5] Starting Softrenix Pay services..." -ForegroundColor Cyan

$serveProc = Start-Process -FilePath $PhpExe `
    -ArgumentList "artisan", "serve", "--host=$BindHost", "--port=$Port" `
    -WorkingDirectory $ProjectRoot `
    -RedirectStandardOutput (Join-Path $LogDir "serve.out.log") `
    -RedirectStandardError (Join-Path $LogDir "serve.err.log") `
    -WindowStyle Hidden -PassThru

$queueProc = Start-Process -FilePath $PhpExe `
    -ArgumentList "artisan", "queue:work", "--tries=3", "--timeout=90" `
    -WorkingDirectory $ProjectRoot `
    -RedirectStandardOutput (Join-Path $LogDir "queue.out.log") `
    -RedirectStandardError (Join-Path $LogDir "queue.err.log") `
    -WindowStyle Hidden -PassThru

$schedProc = Start-Process -FilePath $PhpExe `
    -ArgumentList "artisan", "schedule:work" `
    -WorkingDirectory $ProjectRoot `
    -RedirectStandardOutput (Join-Path $LogDir "scheduler.out.log") `
    -RedirectStandardError (Join-Path $LogDir "scheduler.err.log") `
    -WindowStyle Hidden -PassThru

$pids = [ordered]@{
    port      = $Port
    serve     = $serveProc.Id
    queue     = $queueProc.Id
    scheduler = $schedProc.Id
}
$pids | ConvertTo-Json | Set-Content $PidFile -Encoding UTF8

Start-Sleep -Seconds 2
$url = "http://${BindHost}:${Port}"

Write-Host ""
Write-Host "Softrenix Pay (UPI Gateway Sandbox) started:" -ForegroundColor Green
Write-Host "  URL       : $url"
Write-Host "  Server    : PID $($serveProc.Id)"
Write-Host "  Queue     : PID $($queueProc.Id)"
Write-Host "  Scheduler : PID $($schedProc.Id)"
Write-Host "  Stop with : .\STOP_GATEWAY.ps1"
Write-Host ""

if (-not $NoBrowser) {
    Start-Process $url
}
