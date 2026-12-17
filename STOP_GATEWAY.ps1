$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$PidFile = Join-Path $ProjectRoot "storage\logs\gateway-pids.json"

if (-not (Test-Path $PidFile)) {
    Write-Host "No PID file found ($PidFile). No tracked Softrenix Pay processes to stop." -ForegroundColor Yellow
    exit 0
}

$pids = Get-Content $PidFile -Raw | ConvertFrom-Json
$trackedPort = $null
foreach ($entry in $pids.PSObject.Properties) {
    $name = $entry.Name
    if ($name -eq "port") {
        $trackedPort = [int]$entry.Value
        continue
    }
    $procId = [int]$entry.Value
    $cim = Get-CimInstance Win32_Process -Filter "ProcessId = $procId" -ErrorAction SilentlyContinue
    if ($cim -and $cim.Name -eq "php.exe" -and $cim.CommandLine -match "artisan") {
        Write-Host "Stopping $name (PID $procId)..." -ForegroundColor Cyan
        $children = Get-CimInstance Win32_Process -Filter "ParentProcessId = $procId" -ErrorAction SilentlyContinue
        foreach ($child in $children) {
            if ($child.Name -eq "php.exe") {
                Stop-Process -Id $child.ProcessId -Force -ErrorAction SilentlyContinue
            }
        }
        Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
    } else {
        Write-Host "Skipping $name (PID $procId) - not running or not an artisan process." -ForegroundColor DarkGray
    }
}

if ($trackedPort) {
    $listeners = Get-NetTCPConnection -LocalPort $trackedPort -State Listen -ErrorAction SilentlyContinue
    foreach ($l in $listeners) {
        $cim = Get-CimInstance Win32_Process -Filter "ProcessId = $($l.OwningProcess)" -ErrorAction SilentlyContinue
        if ($cim -and $cim.Name -eq "php.exe" -and $cim.CommandLine -match [regex]::Escape($ProjectRoot)) {
            Write-Host "Stopping built-in PHP server on port $trackedPort (PID $($l.OwningProcess))..." -ForegroundColor Cyan
            Stop-Process -Id $l.OwningProcess -Force -ErrorAction SilentlyContinue
        }
    }
}

Remove-Item $PidFile -Force -ErrorAction SilentlyContinue
Write-Host "Softrenix Pay processes stopped safely. Other PHP/MySQL apps were preserved." -ForegroundColor Green
