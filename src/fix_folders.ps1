# Fix folder names on Desktop
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$desktop = [Environment]::GetFolderPath('Desktop')

# Remove incorrectly named folders
$badFolders = Get-ChildItem $desktop -Directory | Where-Object {
    $_.Name -match '繧' -or $_.Name -match '繝' -or $_.Name -match '逕' -or $_.Name -match '莠'
}

foreach ($f in $badFolders) {
    Write-Host "Removing: $($f.Name)"
    Remove-Item $f.FullName -Recurse -Force
}

# Create correct folders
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
Write-Host "Desktop folders:"
Get-ChildItem $desktop -Directory | ForEach-Object { Write-Host "  - $($_.Name)" }
