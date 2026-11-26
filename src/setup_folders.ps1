# Setup archive folders on Desktop
$desktop = [Environment]::GetFolderPath('Desktop')
Write-Host "Desktop path: $desktop"

# Create folders
$folders = @('Input', 'レセコン', 'ネットワークストレージ人間用', 'ネットワークストレージシステム用')
foreach ($f in $folders) {
    $path = Join-Path $desktop $f
    if (-not (Test-Path $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Host "Created: $f"
    } else {
        Write-Host "Exists: $f"
    }
}

Write-Host ""
Write-Host "Folder structure ready:"
Get-ChildItem $desktop -Directory | Where-Object { $folders -contains $_.Name } | ForEach-Object { Write-Host "  - $($_.Name)" }
