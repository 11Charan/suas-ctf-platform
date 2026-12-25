param(
    [switch]$WithVMs,
    [switch]$WithoutVMs
)

$ErrorActionPreference = 'Stop'
$RepositoryRoot = $PSScriptRoot
$ComposeFile = Join-Path $RepositoryRoot 'docker-compose.yaml'
$WebsockifyRoot = Join-Path $RepositoryRoot 'infrastructure\websockify'
$FrontendRoot = Join-Path $WebsockifyRoot 'novnc'
$FrontendDist = Join-Path $FrontendRoot 'dist'
$WebsockifyExe = Join-Path $WebsockifyRoot 'websockify.exe'
$VmRoot = Join-Path $RepositoryRoot 'infrastructure\virtual-machines'
$VmDisk = Join-Path $VmRoot 'build\windows_pwsh_lab.qcow2'
$QemuExe = Join-Path $RepositoryRoot 'tools\qemu\qemu-system-x86_64.exe'
$QmpPort = 5913
$StateRoot = Join-Path $RepositoryRoot '.suas-state'
$StateFile = Join-Path $StateRoot 'local-vm.json'

function Get-ProjectQemuProcess {
    if (-not (Test-Path -LiteralPath $QemuExe)) { return @() }

    $resolvedDisk = [System.IO.Path]::GetFullPath($VmDisk)
    return @(Get-CimInstance Win32_Process -Filter "Name = 'qemu-system-x86_64.exe'" |
        Where-Object {
            $_.ExecutablePath -and
            $_.ExecutablePath.Equals($QemuExe, [System.StringComparison]::OrdinalIgnoreCase) -and
            $_.CommandLine -and
            $_.CommandLine.IndexOf($resolvedDisk, [System.StringComparison]::OrdinalIgnoreCase) -ge 0
        })
}

function Test-TcpPort {
    param([int]$Port)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $result = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        if (-not $result.AsyncWaitHandle.WaitOne(500)) { return $false }
        $client.EndConnect($result)
        return $true
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

Write-Host "`n=== Starting SUAS CTF platform ===" -ForegroundColor Cyan

if ($WithVMs -and $WithoutVMs) {
    throw 'Choose either the default VM startup or -WithoutVMs, not both switches.'
}
$StartWindowsVm = -not $WithoutVMs

if ($StartWindowsVm -and -not (Test-Path -LiteralPath $VmDisk -PathType Leaf)) {
    throw "Windows lab disk is missing: $VmDisk`nBuild it first with .\build-windows-vm.ps1 after supplying the Windows ISO and local Packer variables."
}

if (-not (Test-Path -LiteralPath $ComposeFile)) {
    throw "Docker Compose file was not found: $ComposeFile"
}

$DockerCommand = Get-Command docker -ErrorAction SilentlyContinue
if (-not $DockerCommand) {
    throw 'Docker CLI was not found. Install Docker Desktop and ensure docker.exe is on PATH.'
}

$DockerReady = $false
try {
    & $DockerCommand.Source info *> $null
    $DockerReady = ($LASTEXITCODE -eq 0)
} catch {
    $DockerReady = $false
}

if (-not $DockerReady) {
    $DockerCandidates = @(
        (Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\Docker Desktop.exe')
    )
    $DockerDesktopExe = $DockerCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

    if (-not $DockerDesktopExe) {
        throw 'Docker engine is unavailable and Docker Desktop was not found in its standard install locations.'
    }

    $DesktopProcess = Get-Process -Name 'Docker Desktop' -ErrorAction SilentlyContinue
    if (-not $DesktopProcess) {
        Write-Host 'Starting Docker Desktop...'
        Start-Process -FilePath $DockerDesktopExe | Out-Null
    } else {
        Write-Host 'Docker Desktop is running; waiting for its engine...'
    }

    Write-Host 'Waiting for Docker engine...'
    for ($attempt = 0; $attempt -lt 90; $attempt++) {
        Start-Sleep -Seconds 2
        try {
            & $DockerCommand.Source info *> $null
            if ($LASTEXITCODE -eq 0) {
                $DockerReady = $true
                break
            }
        } catch {
            # Docker Desktop can report transient startup errors while its engine starts.
        }
    }
}

if (-not $DockerReady) {
    throw 'Docker engine did not become available within three minutes. Check Docker Desktop and try again.'
}
Write-Host 'Docker engine is ready.' -ForegroundColor Green

Write-Host 'Starting WorkAdventure with the repository Compose project...'
Push-Location $RepositoryRoot
try {
    & $DockerCommand.Source compose -f $ComposeFile up -d
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Compose startup failed with exit code $LASTEXITCODE."
    }
} finally {
    Pop-Location
}
Write-Host 'WorkAdventure Compose services started.' -ForegroundColor Green

$HostName = 'workadventure.localhost'
$EnvFile = Join-Path $RepositoryRoot '.env'
if (Test-Path -LiteralPath $EnvFile) {
    $HostSetting = Get-Content -LiteralPath $EnvFile | Where-Object { $_ -match '^\s*HOST_NAME\s*=' } | Select-Object -First 1
    if ($HostSetting -match '^\s*HOST_NAME\s*=\s*(.*?)\s*$') {
        $HostName = $Matches[1].Trim('"', "'")
    }
}

Write-Host "Platform: http://$HostName/"
Write-Host "Windows PowerShell CTF room: http://$HostName/_/global/maps.$HostName/powershell_lab/office_lab.json"
Write-Host 'Traefik dashboard: http://localhost:8080/'

if (-not $StartWindowsVm) {
    Write-Host 'VMs were not requested; no QEMU or Websockify process was started.' -ForegroundColor Green
    return
}

foreach ($requiredPath in @($QemuExe)) {
    if (-not (Test-Path -LiteralPath $requiredPath)) {
        throw "Required VM executable is missing: $requiredPath"
    }
}

$GoCommand = Get-Command go -ErrorAction SilentlyContinue
$NpmCommand = Get-Command npm.cmd -ErrorAction SilentlyContinue
if (-not $GoCommand) {
    throw 'Go was not found on PATH. Install Go to build the repository Websockify application.'
}
if (-not $NpmCommand) {
    throw 'npm.cmd was not found on PATH. Install Node.js to build the custom Svelte frontend.'
}

$ExistingQemu = @(Get-ProjectQemuProcess)
if ($ExistingQemu.Count -gt 0) {
    Write-Host 'Windows lab VM is already running.' -ForegroundColor Green
} else {
    foreach ($port in @(5912, $QmpPort)) {
        if (Test-TcpPort -Port $port) {
            throw "Port $port is already in use by another process. Stop that service before starting the Windows lab VM."
        }
    }

    Write-Host 'Starting the Windows lab VM with WHPX and isolated networking...'
    $QemuArguments = @(
        '-machine', 'q35,accel=whpx',
        '-cpu', 'max',
        '-smp', '2',
        '-m', '4096',
        '-drive', ('"file=' + $VmDisk + ',format=qcow2,if=ide"'),
        '-display', 'none',
        '-vnc', '127.0.0.1:12',
        '-qmp', "tcp:127.0.0.1:$QmpPort,server=on,wait=off",
        '-net', 'none',
        '-boot', 'order=c'
    )
    $QemuProcess = Start-Process -FilePath $QemuExe -ArgumentList $QemuArguments -PassThru -WorkingDirectory (Split-Path -Parent $QemuExe)
    Start-Sleep -Seconds 2
    $QemuProcess.Refresh()
    if ($QemuProcess.HasExited) {
        throw "QEMU exited during startup (exit code $($QemuProcess.ExitCode)). Check WHPX availability and the VM disk."
    }
    Write-Host 'Windows lab VM started.' -ForegroundColor Green
}

if (-not (Test-Path -LiteralPath (Join-Path $FrontendRoot 'node_modules'))) {
    Write-Host 'Installing frontend dependencies with npm ci...'
    Push-Location $FrontendRoot
    try {
        & $NpmCommand.Source ci
        if ($LASTEXITCODE -ne 0) { throw "npm ci failed with exit code $LASTEXITCODE." }
    } finally {
        Pop-Location
    }
}

Write-Host 'Building the custom Svelte frontend...'
Push-Location $FrontendRoot
try {
    & $NpmCommand.Source run build
    if ($LASTEXITCODE -ne 0) { throw "Frontend build failed with exit code $LASTEXITCODE." }
} finally {
    Pop-Location
}

$WebsockifyConfig = Join-Path $StateRoot 'local-websockify.json'
$ExistingWebsockify = @(Get-CimInstance Win32_Process -Filter "Name = 'websockify.exe'" |
    Where-Object {
        $_.ExecutablePath -and
        $_.ExecutablePath.Equals($WebsockifyExe, [System.StringComparison]::OrdinalIgnoreCase) -and
        $_.CommandLine -and $_.CommandLine.Contains($WebsockifyConfig)
    })

if ($ExistingWebsockify.Count -eq 0) {
    Write-Host 'Building the existing Go Websockify application...'
    $GoCacheDirectory = Join-Path $StateRoot 'go-build-cache'
    $OriginalGoCacheDirectory = $env:GOCACHE
    try {
        New-Item -ItemType Directory -Path $GoCacheDirectory -Force | Out-Null
        $env:GOCACHE = $GoCacheDirectory
        Push-Location $WebsockifyRoot
        try {
            & $GoCommand.Source build -o $WebsockifyExe .
            if ($LASTEXITCODE -ne 0) { throw "Websockify build failed with exit code $LASTEXITCODE." }
        } finally {
            Pop-Location
        }
    } finally {
        if ($null -eq $OriginalGoCacheDirectory) {
            Remove-Item Env:GOCACHE -ErrorAction SilentlyContinue
        } else {
            $env:GOCACHE = $OriginalGoCacheDirectory
        }
    }

    if (Test-TcpPort -Port 6080) {
        throw 'Port 6080 is already in use by another process. Stop that service before starting local Websockify.'
    }

    New-Item -ItemType Directory -Path $StateRoot -Force | Out-Null
    $Configuration = @{
        httpPort = 6080
        webRoot = $FrontendDist
        forwardings = @(
            @{
                defaultVM = @{
                    tcpSocket = '127.0.0.1:5912'
                    webSocket = 'websockify'
                    name = 'Windows PowerShell Lab'
                }
                visitableVMs = @()
                restartableVMs = @()
            }
        )
    }
    $ConfigurationJson = $Configuration | ConvertTo-Json -Depth 6
    [System.IO.File]::WriteAllText($WebsockifyConfig, $ConfigurationJson, [System.Text.UTF8Encoding]::new($false))

    $WebsockifyProcess = Start-Process -FilePath $WebsockifyExe -ArgumentList @('-f', ('"' + $WebsockifyConfig + '"')) -WorkingDirectory $WebsockifyRoot -PassThru
    Start-Sleep -Seconds 2
    $WebsockifyProcess.Refresh()
    if ($WebsockifyProcess.HasExited) {
        throw "Websockify exited during startup (exit code $($WebsockifyProcess.ExitCode)). Check local port 6080 and its configuration."
    }
} else {
    Write-Host 'Local Websockify is already running.' -ForegroundColor Green
}

$CurrentQemu = @(Get-ProjectQemuProcess)
$CurrentWebsockify = @(Get-CimInstance Win32_Process -Filter "Name = 'websockify.exe'" |
    Where-Object {
        $_.ExecutablePath -and
        $_.ExecutablePath.Equals($WebsockifyExe, [System.StringComparison]::OrdinalIgnoreCase) -and
        $_.CommandLine -and $_.CommandLine.Contains($WebsockifyConfig)
    })
if ($CurrentQemu.Count -gt 0 -or $CurrentWebsockify.Count -gt 0) {
    New-Item -ItemType Directory -Path $StateRoot -Force | Out-Null
    $QemuProcessId = $null
    $WebsockifyProcessId = $null
    if ($CurrentQemu.Count -gt 0) { $QemuProcessId = $CurrentQemu[0].ProcessId }
    if ($CurrentWebsockify.Count -gt 0) { $WebsockifyProcessId = $CurrentWebsockify[0].ProcessId }
    [pscustomobject]@{
        QemuProcessId = $QemuProcessId
        WebsockifyProcessId = $WebsockifyProcessId
        WebsockifyConfig = $WebsockifyConfig
        VmDisk = $VmDisk
        QmpPort = $QmpPort
    } | ConvertTo-Json | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

Write-Host "Windows VM interface: http://localhost:6080/?path=websockify"
Write-Host 'VNC forwarding: 127.0.0.1:5912' -ForegroundColor Green
if (-not $env:SIDECAR_URL -or -not $env:JWT_KEY) {
    Write-Host 'Authenticated workspace switching and restart controls need SIDECAR_URL and JWT_KEY.' -ForegroundColor Yellow
}
