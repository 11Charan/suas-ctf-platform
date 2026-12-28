packer {
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = ">= 1.1.0"
    }
  }
}

# =======================
#        Variables
# =======================
variable "iso_url" {
  type    = string
# change the path to your ISO file
  default = "path here"
}

variable "qemu_binary" {
  type = string
}

variable "iso_checksum" {
  type    = string
# you can let the checksum to default ="none" or the true one
  default = "sha256:a6f470ca6d331eb353b815c043e327a347f594f37ff525f17764738fe812852e" 
}

variable "vm_name" {
  type    = string
  default = "windows_pwsh_lab.qcow2"
}

# you can change the variables to yours 
variable "disk_size" {
  type    = string
  default = "40G"
}

variable "cpus" {
  type    = number
  default = 2
}

variable "memory" {
  type    = number
  default = 4096
}

variable "admin_password" {
  type      = string
  sensitive = true
}

variable "vnc_port" {
  type    = number
  default = 5912
}

# =======================
#        Source QEMU
# =======================
source "qemu" "winlab" {
  qemu_binary  = var.qemu_binary

  # ISO
  iso_url      = var.iso_url
  iso_checksum = var.iso_checksum

  # Disk Output
  output_directory = "${abspath(path.root)}/build"
  vm_name          = var.vm_name
  format           = "qcow2"
  disk_size        = var.disk_size
  disk_interface   = "ide"
  accelerator      = "whpx"

  # Materiel
  cpus   = var.cpus
  memory = var.memory

  # Network :default = "NAT"
  net_device = "e1000"

  # VNC
  headless         = true
  display          = "none"
  vnc_bind_address = "127.0.0.1"
  vnc_port_min     = var.vnc_port
  vnc_port_max     = var.vnc_port

  # Disk  A:\ (floppy) ->  XML (http/Autounattend.xml) + directory (script/pwsh-lab)
  floppy_content = {
    "/Autounattend.xml" = templatefile("${abspath(path.root)}/http/Autounattend.xml", {
      admin_password = replace(replace(replace(replace(replace(var.admin_password, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"), "\"", "&quot;"), "'", "&apos;")
    })
  }
  floppy_dirs = ["${abspath(path.root)}/scripts/pwsh-lab"]

  # Communicator Windows
  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.admin_password
  winrm_insecure = true
  winrm_timeout  = "2h"

  boot_wait = "5s"
}

# =======================
#          Build
# =======================
build {
  name    = "windows-powershell-lab"
  sources = ["source.qemu.winlab"]

  provisioner "powershell" {
    inline = [
      "$ErrorActionPreference = 'Stop'",
      "$setupScript = 'A:\\PWSH-LAB\\setup-flags.ps1'",
      "$setupLog = 'C:\\Windows\\Temp\\setup-flags.log'",

      "if (-not (Test-Path -LiteralPath $setupScript -PathType Leaf)) { throw 'setup-flags.ps1 not found on A: drive.' }"
      "& $setupScript",
      "if (-not (Test-Path -LiteralPath $setupLog -PathType Leaf)) { throw 'CTF setup log missing.' }",
      "if ((Get-Content -LiteralPath $setupLog -Raw) -notmatch 'setup-flags.ps1 ended successfully\\.') { throw 'CTF setup did not complete successfully.' }"
    ]
  }

  provisioner "powershell" {
    inline = [
      "$ErrorActionPreference = 'Stop'",
      "$ctfRoot = 'C:\\CTF'",
      "$defenderRoot = Join-Path $ctfRoot 'DefenderRecovery'",

      "$requiredFlags = @('flag0.txt','flag1.txt','flag2_base64.txt','flag3_hex.txt','flag4_reversed.txt','flag5_part1.txt','flag5_part2.txt','flag5_part3.txt','flag5_part4.txt','flag5_part5.txt','flag6_rot13.txt','flag7_rev_b64.txt')",
      "$requiredDefenderFiles = @('DefenderSetup.ps1','Install-DefenderRecovery.ps1','reset.ps1','state.json','verify.ps1')",
      "$requiredRegFiles = @('DisableAntivirusProtection.reg','DisableDefenderandSecurityCenterNotifications.reg','DisableMitigation.reg','DisableSmartScreen.reg','RemovalofWindowsDefenderAntivirus.reg','removedefender.ps1','RemoveDefenderTasks.reg','RemoverofDefenderContextMenu.reg','RemoveSecurityComp.reg','RemoveServices.reg','RemoveShellAssociation.reg','RemoveSignatureUpdates.reg','RemoveStartupEntries.reg','RemoveWindowsWebThreat.reg','WindowsSettingsPageVisibility.reg')",

      "foreach ($file in $requiredFlags) { if (-not (Test-Path -LiteralPath (Join-Path $ctfRoot $file) -PathType Leaf)) { throw \"Missing flag: $file\" } }",
      "foreach ($file in $requiredDefenderFiles) { if (-not (Test-Path -LiteralPath (Join-Path $defenderRoot $file) -PathType Leaf)) { throw \"Missing DefenderRecovery file: $file\" } }",

      "$removeDefender = Join-Path $defenderRoot 'remove-defender'",
      "if (-not (Test-Path -LiteralPath $removeDefender -PathType Container)) { throw 'remove-defender folder missing.' }",

      "foreach ($file in $requiredRegFiles) { if (-not (Test-Path -LiteralPath (Join-Path $removeDefender $file) -PathType Leaf)) { throw \"Missing remove-defender file: $file\" } }",

      "$hiddenItems = @((Join-Path $defenderRoot 'DefenderSetup.ps1'), $removeDefender)",

      "foreach ($path in $hiddenItems) { if (((Get-Item -LiteralPath $path -Force).Attributes -band [System.IO.FileAttributes]::Hidden) -eq 0) { throw \"Expected hidden item: $path\" } }",

      "$packageFiles = @(Get-ChildItem -LiteralPath $defenderRoot -File -Force -Recurse)",
      "if ($packageFiles.Count -ne 20) { throw \"Expected 20 DefenderRecovery files; found $($packageFiles.Count).\" }",

      "Write-Host 'All done'"
    ]
  }
}

