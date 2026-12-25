$ErrorActionPreference = 'Stop'
$RepositoryRoot = $PSScriptRoot
$VmRoot = Join-Path $RepositoryRoot 'infrastructure\virtual-machines'
$PackerExe = Join-Path $RepositoryRoot 'tools\packer.exe'
$QemuExe = Join-Path $RepositoryRoot 'tools\qemu\qemu-system-x86_64.exe'
$QemuImgExe = Join-Path $RepositoryRoot 'tools\qemu\qemu-img.exe'
$IsoPath = Join-Path $RepositoryRoot 'iso\Win10_22H2_English_x64v1.iso'
$VariableFile = Join-Path $VmRoot 'windows-lab.auto.pkrvars.hcl'
$ConfigurationFile = Join-Path $VmRoot 'win-pwsh-lab.pkr.hcl'
$BuildOutputDirectory = Join-Path $VmRoot 'build'
$VmDisk = Join-Path $VmRoot 'build\windows_pwsh_lab.qcow2'
$ExpectedChecksum = 'A6F470CA6D331EB353B815C043E327A347F594F37FF525F17764738FE812852E'
$PackerCacheDirectory = Join-Path $RepositoryRoot '.suas-state\packer-cache'

Write-Host "`n=== Building Windows PowerShell lab VM ===" -ForegroundColor Cyan

foreach ($requiredFile in @($PackerExe, $QemuExe, $QemuImgExe, $IsoPath, $VariableFile, $ConfigurationFile)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        if ($requiredFile -eq $VariableFile) {
            throw "Local Packer variable file is missing: $VariableFile`nCopy windows-lab.auto.pkrvars.example.hcl to windows-lab.auto.pkrvars.hcl and set admin_password locally. Keep the real file private."
        }
        throw "Required build file is missing: $requiredFile"
    }
}

if (Test-Path -LiteralPath $VmDisk) {
    throw "A Windows VM disk already exists at $VmDisk. Move or back it up manually before building a replacement; this script will not overwrite it."
}

if (Test-Path -LiteralPath $BuildOutputDirectory -PathType Container) {
    $ExistingBuildItems = @(Get-ChildItem -LiteralPath $BuildOutputDirectory -Force)
    if ($ExistingBuildItems.Count -gt 0) {
        throw "Packer output directory is not empty: $BuildOutputDirectory. Move or back up its contents manually before building."
    }
    Remove-Item -LiteralPath $BuildOutputDirectory -Force
}

$ActualChecksum = (Get-FileHash -LiteralPath $IsoPath -Algorithm SHA256).Hash.ToUpperInvariant()
if ($ActualChecksum -ne $ExpectedChecksum) {
    throw "Windows ISO checksum mismatch. Expected $ExpectedChecksum; found $ActualChecksum."
}
Write-Host 'Windows ISO checksum verified.' -ForegroundColor Green

$IsoVariable = 'iso_url=' + $IsoPath.Replace('\', '/')
$QemuVariable = 'qemu_binary=' + $QemuExe.Replace('\', '/')
$QemuDirectory = Split-Path -Parent $QemuExe
$OriginalPath = $env:PATH
$OriginalPackerCacheDirectory = $env:PACKER_CACHE_DIR
try {
    New-Item -ItemType Directory -Path $PackerCacheDirectory -Force | Out-Null
    $env:PACKER_CACHE_DIR = $PackerCacheDirectory
    $env:PATH = $QemuDirectory + [System.IO.Path]::PathSeparator + $OriginalPath
    Push-Location $VmRoot
    try {
        Write-Host 'Initializing the QEMU Packer plugin...'
        & $PackerExe init $ConfigurationFile
        if ($LASTEXITCODE -ne 0) {
            throw "Packer plugin initialization failed with exit code $LASTEXITCODE. Check Packer plugin download access."
        }

        Write-Host 'Validating Packer configuration...'
        & $PackerExe validate ('-var-file=' + $VariableFile) -var $IsoVariable -var $QemuVariable $ConfigurationFile
        if ($LASTEXITCODE -ne 0) {
            throw "Packer validation failed with exit code $LASTEXITCODE. Check the local Packer variables and required QEMU plugin."
        }

        Write-Host 'Building the VM. Packer output may take a long time; administrator credentials are marked sensitive.'
        & $PackerExe build ('-var-file=' + $VariableFile) -var $IsoVariable -var $QemuVariable $ConfigurationFile
        if ($LASTEXITCODE -ne 0) {
            throw "Packer build failed with exit code $LASTEXITCODE. Review Packer's error output without sharing credentials."
        }
    } finally {
        Pop-Location
    }
} finally {
    $env:PATH = $OriginalPath
    if ($null -eq $OriginalPackerCacheDirectory) {
        Remove-Item Env:PACKER_CACHE_DIR -ErrorAction SilentlyContinue
    } else {
        $env:PACKER_CACHE_DIR = $OriginalPackerCacheDirectory
    }
}

if (-not (Test-Path -LiteralPath $VmDisk -PathType Leaf)) {
    throw "Packer reported success but the expected disk was not found: $VmDisk"
}

Write-Host "Windows VM build succeeded: $VmDisk" -ForegroundColor Green
