param(
    [switch]$KeepDockerDesktop,
    [int]$VmShutdownTimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$RepositoryRoot = $PSScriptRoot
$ComposeFile = Join-Path $RepositoryRoot 'docker-compose.yaml'
$WebsockifyRoot = Join-Path $RepositoryRoot 'infrastructure\websockify'
$WebsockifyExe = Join-Path $WebsockifyRoot 'websockify.exe'
$VmRoot = Join-Path $RepositoryRoot 'infrastructure\virtual-machines'
$VmDisk = Join-Path $VmRoot 'build\windows_pwsh_lab.qcow2'
$QemuExe = Join-Path $RepositoryRoot 'tools\qemu\qemu-system-x86_64.exe'
$StateRoot = Join-Path $RepositoryRoot '.suas-state'
$StateFile = Join-Path $StateRoot 'local-vm.json'
$WebsockifyConfig = Join-Path $StateRoot 'local-websockify.json'
$QmpPort = 5913

function Get-ProjectQemuProcess {
    if (-not (Test-Path -LiteralPath $QemuExe)) { return @() }

    $resolvedDisk = [System.IO.Path]::GetFullPath($VmDisk)
    return @(Get-CimInstance Win32_Process -Filter "Name = 'qemu-system-x86_64.exe'" -ErrorAction SilentlyContinue |
        Where-Object {
            $_.ExecutablePath -and
            $_.ExecutablePath.Equals($QemuExe, [System.StringComparison]::OrdinalIgnoreCase) -and
            $_.CommandLine -and
            $_.CommandLine.IndexOf($resolvedDisk, [System.StringComparison]::OrdinalIgnoreCase) -ge 0
        })
}

function Send-QemuPowerdown {
    param([int]$Port)

    $client = [System.Net.Sockets.TcpClient]::new()
    $reader = $null
    $writer = $null
    try {
        $client.ReceiveTimeout = 5000
        $client.SendTimeout = 5000
        $client.Connect('127.0.0.1', $Port)
        $stream = $client.GetStream()
        $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::UTF8, $false, 1024, $true)
        $writer = [System.IO.StreamWriter]::new($stream, [System.Text.Encoding]::UTF8, 1024, $true)
        $writer.AutoFlush = $true

        # QMP sends a greeting first. Each command then receives one JSON response line.
        $greeting = $reader.ReadLine()
        if (-not $greeting) { throw 'QEMU did not provide a QMP greeting.' }
        $writer.WriteLine('{"execute":"qmp_capabilities"}')
        $capabilities = $reader.ReadLine()
        if (-not $capabilities -or $capabilities.Contains('"error"')) {
            throw "QEMU rejected QMP capabilities negotiation: $capabilities"
        }
        $writer.WriteLine('{"execute":"system_powerdown"}')
        $response = $reader.ReadLine()
        if (-not $response -or $response.Contains('"error"')) {
            throw "QEMU rejected the guest powerdown request: $response"
        }
    } finally {
        if ($reader) { $reader.Dispose() }
        if ($writer) { $writer.Dispose() }
        $client.Dispose()
    }
}

Write-Host "`n=== Stopping SUAS CTF platform ===" -ForegroundColor Cyan

$SavedState = $null
if (Test-Path -LiteralPath $StateFile -PathType Leaf) {
    try {
        $SavedState = Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json -ErrorAction Stop
        if ($SavedState.QmpPort -and [int]$SavedState.QmpPort -gt 0) {
            $QmpPort = [int]$SavedState.QmpPort
        }
    } catch {
        Write-Warning "Could not read the previous lab state file; process discovery will be used. $($_.Exception.Message)"
    }
}

$QemuProcesses = @(Get-ProjectQemuProcess)
foreach ($QemuProcess in $QemuProcesses) {
    $QemuPid = [int]$QemuProcess.ProcessId
    Write-Host "Requesting a normal Windows shutdown for lab VM process $QemuPid..."
    try {
        Send-QemuPowerdown -Port $QmpPort
    } catch {
        Write-Warning "Could not send the QMP shutdown request: $($_.Exception.Message)"
    }

    $deadline = (Get-Date).AddSeconds([Math]::Max(0, $VmShutdownTimeoutSeconds))
    do {
        $process = Get-Process -Id $QemuPid -ErrorAction SilentlyContinue
        if (-not $process) { break }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $deadline)

    if (Get-Process -Id $QemuPid -ErrorAction SilentlyContinue) {
        Write-Warning "Windows did not finish shutting down within $VmShutdownTimeoutSeconds seconds. Stopping QEMU now; unsaved guest changes may be lost."
        Stop-Process -Id $QemuPid -Force -ErrorAction Stop
        Wait-Process -Id $QemuPid -Timeout 15 -ErrorAction SilentlyContinue
    }
}
if ($QemuProcesses.Count -eq 0) {
    Write-Host 'Windows lab VM is already stopped.'
}

$WebsockifyProcesses = @(Get-CimInstance Win32_Process -Filter "Name = 'websockify.exe'" -ErrorAction SilentlyContinue |
    Where-Object {
        $_.ExecutablePath -and
        $_.ExecutablePath.Equals($WebsockifyExe, [System.StringComparison]::OrdinalIgnoreCase) -and
        $_.CommandLine -and
        $_.CommandLine.Contains($WebsockifyConfig)
    })
foreach ($WebsockifyProcess in $WebsockifyProcesses) {
    Write-Host "Stopping project Websockify process $($WebsockifyProcess.ProcessId)..."
    Stop-Process -Id $WebsockifyProcess.ProcessId -ErrorAction Stop
}
if ($WebsockifyProcesses.Count -eq 0) {
    Write-Host 'Project Websockify is already stopped.'
}

$DockerCommand = Get-Command docker -ErrorAction SilentlyContinue
if ($DockerCommand -and (Test-Path -LiteralPath $ComposeFile)) {
    Write-Host 'Stopping the repository Docker Compose project...'
    Push-Location $RepositoryRoot
    try {
        & $DockerCommand.Source compose -f $ComposeFile down
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Docker Compose shutdown returned exit code $LASTEXITCODE; Docker Desktop shutdown will still be attempted."
        }
    } finally {
        Pop-Location
    }
} else {
    Write-Host 'Docker CLI or project Compose file is unavailable; no Docker containers were stopped.' -ForegroundColor Yellow
}

if ($DockerCommand -and -not $KeepDockerDesktop) {
    Write-Host 'Stopping Docker Desktop (this also stops its engine for other projects)...'
    & $DockerCommand.Source desktop stop --timeout 120
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Desktop did not stop cleanly (exit code $LASTEXITCODE). Check Docker Desktop, then run 'docker desktop stop' manually."
    }
    Write-Host 'Docker Desktop stopped.' -ForegroundColor Green

    $WslCommand = Get-Command wsl.exe -ErrorAction SilentlyContinue
    if ($WslCommand) {
        Write-Host 'Shutting down WSL to stop vmmemWSL (this also stops other running WSL distributions)...'
        & $WslCommand.Source --shutdown
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "WSL shutdown returned exit code $LASTEXITCODE. Run 'wsl --shutdown' from an elevated PowerShell window; vmmemWSL may remain running."
        }
    } else {
        Write-Warning 'wsl.exe was not found; vmmemWSL may remain running.'
    }
} elseif ($KeepDockerDesktop) {
    Write-Host 'Docker Desktop was left running because -KeepDockerDesktop was specified.' -ForegroundColor Yellow
}

if (Test-Path -LiteralPath $StateFile -PathType Leaf) {
    Remove-Item -LiteralPath $StateFile -Force
}
if (Test-Path -LiteralPath $WebsockifyConfig -PathType Leaf) {
    Remove-Item -LiteralPath $WebsockifyConfig -Force
}

Write-Host 'SUAS CTF platform, Windows lab VM, and project Websockify are stopped.' -ForegroundColor Green
if (-not $KeepDockerDesktop) {
    Write-Host 'Docker Desktop was also stopped, followed by WSL shutdown.'
}
