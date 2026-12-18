# Checks this Windows computer is ready for the course stack.
# Run from the repository folder:  powershell -ExecutionPolicy Bypass -File scripts\check_env.ps1
Set-Location (Join-Path $PSScriptRoot "..")
$bad = $false
function Pass($m) { Write-Host "  OK    $m" -ForegroundColor Green }
function Fix($m)  { Write-Host "  FIX   $m" -ForegroundColor Yellow; $script:bad = $true }

Write-Host "ITCET-706 lab: environment check"
if (Get-Command git -ErrorAction SilentlyContinue) { Pass (git --version) } else { Fix "Git is not installed" }
if (Get-Command docker -ErrorAction SilentlyContinue) {
  Pass (docker --version)
  docker info *> $null; if ($LASTEXITCODE -eq 0) { Pass "Docker is running" } else { Fix "Docker is installed but not running: start Docker Desktop" }
  docker compose version *> $null; if ($LASTEXITCODE -eq 0) { Pass "Docker Compose available" } else { Fix "Docker Compose v2 missing: update Docker Desktop" }
} else { Fix "Docker is not installed (see SETUP.md)" }

wsl --status *> $null; if ($LASTEXITCODE -eq 0) { Pass "WSL 2 available" } else { Fix "WSL 2 not found: run 'wsl --install' as administrator, then restart" }

docker info *> $null
if ($LASTEXITCODE -eq 0) {
  $dmem = [math]::Round((docker info --format '{{.MemTotal}}') / 1GB, 1)
  if ($dmem -ge 3.5) { Pass "Docker memory: $dmem GB" } else { Fix "Docker memory: only $dmem GB (4 GB or more recommended; see SETUP.md, 'Memory')" }
}

$drive = (Get-Location).Drive
$free = [math]::Floor($drive.Free / 1GB)
if ($free -ge 10) { Pass "Disk: $free GB free" } else { Fix "Disk: only $free GB free (need about 10 GB)" }
$mem = [math]::Floor((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
if ($mem -ge 8) { Pass "Memory: $mem GB" } else { Fix "Memory: $mem GB (8 GB or more recommended; consider Codespaces)" }

foreach ($p in 8888, 5432, 4040, 8088) {
  $used = Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue
  if (-not $used) { Pass "Port $p free" }
  else {
    $ours = (docker ps --format '{{.Ports}}' 2>$null) -match "127.0.0.1:$p->"
    if ($ours) { Pass "Port $p used by the course stack" } else { Fix "Port $p is already used by another program (for 5432, a local PostgreSQL: set PG_PORT in .env)" }
  }
}

$n = (Get-ChildItem data\olist\*.csv -ErrorAction SilentlyContinue).Count
if ($n -eq 9) { Pass "Olist data: 9 CSV files" } else { Fix "Olist data: found $n of 9 CSV files in data\olist (run scripts\get_olist.ps1)" }

if ($bad) { Write-Host "Fix the items marked FIX, then run this again." } else { Write-Host "All good: run 'docker compose up -d'." }
