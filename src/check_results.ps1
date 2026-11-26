# Check archive results
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$desktop = [Environment]::GetFolderPath('Desktop')

Write-Host "=== レセコン ==="
$resekon = Join-Path $desktop 'レセコン'
if (Test-Path $resekon) {
    Get-ChildItem $resekon | ForEach-Object { Write-Host "  $($_.Name)" }
} else {
    Write-Host "  (folder not found)"
}

Write-Host ""
Write-Host "=== ネットワークストレージシステム用 ==="
$system = Join-Path $desktop 'ネットワークストレージシステム用'
if (Test-Path $system) {
    Get-ChildItem $system | ForEach-Object { Write-Host "  $($_.Name)" }
} else {
    Write-Host "  (folder not found)"
}

Write-Host ""
Write-Host "=== ネットワークストレージ人間用 ==="
$human = Join-Path $desktop 'ネットワークストレージ人間用'
if (Test-Path $human) {
    Get-ChildItem $human -Recurse | ForEach-Object {
        $rel = $_.FullName.Replace($human, '')
        Write-Host "  $rel"
    }
} else {
    Write-Host "  (folder not found)"
}
