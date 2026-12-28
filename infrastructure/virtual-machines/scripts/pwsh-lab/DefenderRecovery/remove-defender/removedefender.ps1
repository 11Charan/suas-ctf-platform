$Root = $PSScriptRoot

$Files = @(
    Get-ChildItem -Path $Root -Filter "*.reg" -File -Recurse |
    Sort-Object FullName
)

while ($true) {
    Clear-Host

    Write-Host "Reg file menu"
    Write-Hoat ""

    for ($i = 0; $i -lt $Files.Count; $i++) {
        $Relative = $Files[$i].FullName.Substring($Root.Length).TrimStart('\')
        Write-Host "[$($i + 1)] $Relative"
    }

    Write-Host ""
    Write-Host "[A] Preview ALL files"
    Write-Host "[Q] Quit"

    $Choice = Read-Host "Enter your choice"

    if ($Choice -eq "Q") {
        break
    }

    if ($Choice -eq "A") {
        $SelectedFiles = $Files
    }
    else {
        $Number = 0

        if (-not [int]::TryParse($Choice, [ref]$Number) -or
            $Number -lt 1 -or $Number -gt $Files.Count) {
            Write-Host "Invalid selection." -ForegroundColor Red
            Start-Sleep 2
            continue
        }

        $SelectedFiles = @($Files[$Number - 1])
    }

    foreach ($File in $SelectedFiles) {
        Write-Host "`n$($File.Name)" -ForegroundColor Cyan
        Get-Content -LiteralPath $File.FullName
    }

    Read-Host "`nPress Enter to return to menu"
}
