# One-step setup for Windows 10/11: installs Python 3.12 and MySQL with
# winget if they are missing, starts MySQL, rebuilds the database from
# sql/01-07, prepares .env and .venv and starts the web app. Double-click
# start.bat in the repository folder, or run:
#   powershell -ExecutionPolicy Bypass -File scripts\setup_windows.ps1 [-NoRebuild]
# reset.bat runs it with -ResetOnly: rebuild the database and stop.
# Run it again at any time for a clean rebuild.
param(
    [switch]$NoRebuild,
    [switch]$ResetOnly,
    [switch]$InitMySQL,
    [string]$StartService,
    [string]$MySQLBin
)

$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

$DataDir = Join-Path $env:ProgramData 'SE2230-MySQL'
$ServiceName = 'SE2230MySQL'

function Say([string]$Text) { Write-Host "`n==> $Text" -ForegroundColor Cyan }
function Die([string]$Text) { Write-Host "`nERROR: $Text" -ForegroundColor Red; exit 1 }

function Update-PathFromRegistry {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

# ------------------------------------------------ steps that need administrator rights
if ($InitMySQL) {
    # A MySQL installed with winget has no data folder and no Windows service
    # yet. Create both, with an empty root password on this local server.
    $bin = Split-Path -Parent $MySQLBin
    $mysqld = Join-Path $bin 'mysqld.exe'
    $base = Split-Path -Parent $bin
    $data = Join-Path $DataDir 'data'
    $ini = Join-Path $DataDir 'my.ini'
    New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
    if (-not (Test-Path $data)) {
        $lines = @('[mysqld]', "basedir=$($base -replace '\\', '/')", "datadir=$($data -replace '\\', '/')", 'port=3306')
        Set-Content -Path $ini -Value $lines -Encoding ASCII
        & $mysqld "--defaults-file=$ini" --initialize-insecure --console
        if ($LASTEXITCODE -ne 0) { Read-Host 'mysqld --initialize failed. Press Enter'; exit 1 }
    }
    if (-not (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue)) {
        & $mysqld --install $ServiceName "--defaults-file=$ini"
        if ($LASTEXITCODE -ne 0) { Read-Host 'mysqld --install failed. Press Enter'; exit 1 }
    }
    Start-Service -Name $ServiceName
    exit 0
}
if ($StartService) {
    Start-Service -Name $StartService
    exit 0
}

function Invoke-Elevated([string[]]$Arguments) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"") + $Arguments
    try {
        $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru -ArgumentList $argList
    } catch {
        Die 'Administrator rights are needed for this step, and the request was declined.'
    }
    return $p.ExitCode
}

function Test-Winget {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Die 'winget was not found. Install "App Installer" from the Microsoft Store, or install Python 3.12 (https://www.python.org/downloads/) and MySQL 8 (https://dev.mysql.com/downloads/installer/) yourself, then run start.bat again.'
    }
}

# ------------------------------------------------ Python
function Find-Python {
    $check = 'import sys, venv, ensurepip; print(sys.executable) if sys.version_info >= (3, 10) else None'
    $candidates = @(
        @{ Exe = 'py'; Args = @('-3') },
        @{ Exe = 'python'; Args = @() },
        @{ Exe = "$env:LOCALAPPDATA\Programs\Python\Python312\python.exe"; Args = @() }
    )
    foreach ($c in $candidates) {
        $exe = $c.Exe
        $rest = $c.Args
        if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) { continue }
        $out = & $exe @rest -c $check 2>$null
        if ($LASTEXITCODE -eq 0 -and $out) { return ($out | Select-Object -Last 1).Trim() }
    }
    return $null
}

$Python = Find-Python
if (-not $Python) {
    Say 'Installing Python 3.12 with winget'
    Test-Winget
    winget install -e --id Python.Python.3.12 --scope user --silent --accept-package-agreements --accept-source-agreements
    Update-PathFromRegistry
    $Python = Find-Python
    if (-not $Python) { Die 'Python 3.12 was installed but could not be found. Close this window and run start.bat again.' }
}
Write-Host "Python: $Python"

# ------------------------------------------------ MySQL
function Find-MySQL {
    $list = @()
    $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
    if ($cmd) { $list += $cmd.Source }
    foreach ($dir in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (-not $dir) { continue }
        $list += Get-ChildItem -Path "$dir\MySQL\MySQL Server *\bin\mysql.exe" -ErrorAction SilentlyContinue |
                 Sort-Object FullName -Descending | ForEach-Object { $_.FullName }
    }
    foreach ($m in $list) {
        $v = & $m --version 2>$null
        if ($v -match 'Ver (\d+)\.' -and [int]$Matches[1] -ge 8 -and $v -notmatch 'MariaDB') { return $m }
    }
    return $null
}

$MySQL = Find-MySQL
if (-not $MySQL) {
    Say 'Installing MySQL with winget (Windows asks for administrator rights)'
    Test-Winget
    winget install -e --id Oracle.MySQL --silent --accept-package-agreements --accept-source-agreements
    Update-PathFromRegistry
    $MySQL = Find-MySQL
    if (-not $MySQL) { Die 'MySQL was installed but mysql.exe could not be found. Close this window and run start.bat again.' }
}
Write-Host "MySQL client: $MySQL"
$MySQLAdmin = Join-Path (Split-Path -Parent $MySQL) 'mysqladmin.exe'

function Test-MySQLUp {
    & $MySQLAdmin -h localhost -u root --connect-timeout=2 ping *> $null
    return ($LASTEXITCODE -eq 0)
}

Say 'Starting MySQL'
if (-not (Test-MySQLUp)) {
    $service = Get-CimInstance Win32_Service | Where-Object { $_.PathName -match 'mysqld' } | Select-Object -First 1
    if ($service) {
        Write-Host "Starting the Windows service $($service.Name) (Windows asks for administrator rights)"
        if ((Invoke-Elevated @('-StartService', $service.Name)) -ne 0) { Die "Could not start the service $($service.Name)." }
    } else {
        Write-Host 'Creating the MySQL data folder and Windows service (Windows asks for administrator rights)'
        if ((Invoke-Elevated @('-InitMySQL', '-MySQLBin', "`"$MySQL`"")) -ne 0) { Die 'Could not set up the MySQL server.' }
    }
    for ($i = 0; $i -lt 30; $i++) {
        if (Test-MySQLUp) { break }
        Start-Sleep -Seconds 1
    }
    if (-not (Test-MySQLUp)) { Die 'MySQL did not start. Open services.msc and check the MySQL service.' }
}

# ------------------------------------------------ the rest
$helperArgs = @((Join-Path $Root 'scripts\setup_app.py'), '--mysql-bin', $MySQL)
if ($NoRebuild) { $helperArgs += '--no-rebuild' }
if ($ResetOnly) { $helperArgs += '--rebuild-only' }
& $Python @helperArgs
exit $LASTEXITCODE
