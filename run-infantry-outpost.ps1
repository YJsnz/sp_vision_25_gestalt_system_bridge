param(
    [string]$GameExe = 'XXX\Gestalt_System.exe',
    [string]$VcpkgRoot = 'D:\GestaltVision\vcpkg',
    [int]$MapId = 4,
    [int]$TimeoutSeconds = 300,
    [int]$DumpEvery = 10
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot
$GestaltExe = Join-Path $RepoRoot 'build\Release\gestalt.exe'
$Config = Join-Path $RepoRoot 'configs\gestalt_infantry_outpost.yaml'
$PythonExe = Join-Path $RepoRoot '.venv\Scripts\python.exe'
$WsProbe = Join-Path $RepoRoot 'tools\ws_port_probe.py'
$VcpkgBin = Join-Path $VcpkgRoot 'installed\x64-windows\bin'
$OpenVinoBin = Join-Path $RepoRoot '.venv\Lib\site-packages\openvino\libs'

foreach ($required in @(
    $GameExe,
    $GestaltExe,
    $Config,
    $PythonExe,
    $WsProbe,
    $VcpkgBin,
    $OpenVinoBin
)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Required path not found: $required"
    }
}

function Get-GameProcess {
    Get-Process -Name 'RobotBridgeDemo-Win64-Shipping' -ErrorAction SilentlyContinue |
        Sort-Object StartTime -Descending |
        Select-Object -First 1
}

function Get-ListenerPorts([int]$ProcessId) {
    $ports = foreach ($line in (netstat -ano -p tcp)) {
        if ($line -match '^\s*TCP\s+127\.0\.0\.1:(\d+)\s+\S+\s+LISTENING\s+(\d+)\s*$') {
            if ([int]$Matches[2] -eq $ProcessId) {
                [int]$Matches[1]
            }
        }
    }
    $ports | Sort-Object -Unique
}

function Find-WebSocketPort([int]$ProcessId) {
    foreach ($port in (Get-ListenerPorts $ProcessId)) {
        & $PythonExe $WsProbe $port 2>$null
        if ($LASTEXITCODE -eq 0) {
            return $port
        }
    }
    return 0
}

Write-Host 'Closing old Gestalt game processes...'
Get-Process -Name 'RobotBridgeDemo-Win64-Shipping','Gestalt_System' `
    -ErrorAction SilentlyContinue |
    Stop-Process -Force
Start-Sleep -Seconds 2

$gameArgs = @(
    '-externalvisioncontrol',
    '-automationcontrol',
    '-visionbridge',
    '-wsbind=127.0.0.1',
    '-AutoStart',
    "-MapId=$MapId",
    '-SkipMatchStart',
    '-windowed',
    '-ResX=1280',
    '-ResY=720'
)

Write-Host "Starting Gestalt game: $GameExe"
Start-Process -FilePath $GameExe -ArgumentList $gameArgs

$deadline = (Get-Date).AddSeconds(60)
do {
    Start-Sleep -Milliseconds 500
    $game = Get-GameProcess
} until ($game -or (Get-Date) -gt $deadline)

if (-not $game) {
    throw 'The Gestalt game process did not start within 60 seconds.'
}

Write-Host "Game PID: $($game.Id)"
Write-Host 'Waiting for the WebSocket bridge...'

$deadline = (Get-Date).AddSeconds(45)
$wsPort = 0
do {
    $wsPort = Find-WebSocketPort $game.Id
    if (-not $wsPort) {
        Start-Sleep -Milliseconds 500
    }
} until ($wsPort -or (Get-Date) -gt $deadline)

if (-not $wsPort) {
    throw 'Could not find the Gestalt WebSocket bridge port.'
}

$env:PATH = "$VcpkgBin;$OpenVinoBin;$env:PATH"

Write-Host "WebSocket port: $wsPort"
Write-Host 'Starting the infantry high-ground outpost test...'
Write-Host "Debug images: $(Join-Path $RepoRoot 'ui_dump')"
Write-Host "Select the reprojection window and press q to stop safely."

Push-Location $RepoRoot
try {
    & $GestaltExe `
        $wsPort `
        $Config `
        '--setup=1' `
        '--fire=1' `
        '--keyboard=0' `
        "--timeout=$TimeoutSeconds" `
        "--dumpui=$DumpEvery"
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
