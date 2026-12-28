# setup-flags.ps1
# Deploy multiple CTF flags of increasing difficulty.
# Compatible PowerShell 5.1 (Windows 10). Use as Administrator.

$ErrorActionPreference = 'Stop'
$LogFile = 'C:\Windows\Temp\setup-flags.log'

function Log {
    param([string]$msg)
    $ts = (Get-Date).ToString('s')
    "$ts : $msg" | Out-File -FilePath $LogFile -Append -Encoding UTF8
}

Log "setup-flags.ps1 started."

# Locate source directory
$sourceScripts = $null
if (Test-Path 'A:\PWSH-LAB') {
    $sourceScripts = 'A:\PWSH-LAB'
    Log "Found scripts on A: ($sourceScripts)"
}
elseif (Test-Path 'C:\Temp\scripts\pwsh-lab') {
    $sourceScripts = 'C:\Temp\scripts\pwsh-lab'
    Log "Using fallback source directory."
}
else {
    throw "PWSH-LAB source directory not found."
}

$challengeSource = Join-Path $sourceScripts 'DefenderRecovery\remove-defender'
$regDirectory = 'C:\CTF\DefenderRecovery\remove-defender'

if (-not (Test-Path -LiteralPath $challengeSource -PathType Container)) {
    throw "remove-defender source directory not found: $challengeSource"
}

New-Item -ItemType Directory -Path $regDirectory -Force | Out-Null

$regFiles = @(
    'DisableAntivirusProtection.reg',
    'DisableDefenderandSecurityCenterNotifications.reg',
    'DisableMitigation.reg',
    'DisableSmartScreen.reg',
    'RemovalofWindowsDefenderAntivirus.reg',
    'removedefender.ps1',
    'RemoveDefenderTasks.reg',
    'RemoverofDefenderContextMenu.reg',
    'RemoveSecurityComp.reg',
    'RemoveServices.reg',
    'RemoveShellAssociation.reg',
    'RemoveSignatureUpdates.reg',
    'RemoveStartupEntries.reg',
    'RemoveWindowsWebThreat.reg',
    'WindowsSettingsPageVisibility.reg'
)

foreach ($file in $regFiles) {
    $sourceFile = Join-Path $challengeSource $file

    if (-not (Test-Path -LiteralPath $sourceFile -PathType Leaf)) {
        throw "Missing source file: $sourceFile"
    }

    Copy-Item -LiteralPath $sourceFile -Destination $regDirectory -Force
    Log "Copied $file"
}

(Get-Item -LiteralPath $regDirectory).Attributes = 'Hidden'

Log "Deployed all 15 remove-defender files."
Log "setup-flags.ps1 ended."