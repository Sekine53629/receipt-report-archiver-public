# Create test files in Input folder
$desktop = [Environment]::GetFolderPath('Desktop')
$input = Join-Path $desktop 'Input'

# Create test files
$testFiles = @(
    '03_MTtgft10445145626202509000.pdf',
    'RThenr2044514562650706.csv',
    'RTedbn1044514562202511.csv',
    'RTpjry10445145626001.csv',
    'RTfixf1044514562650706.csv'
)

foreach ($f in $testFiles) {
    $path = Join-Path $input $f
    if (-not (Test-Path $path)) {
        New-Item -ItemType File -Path $path -Force | Out-Null
        Write-Host "Created: $f"
    } else {
        Write-Host "Exists: $f"
    }
}

Write-Host ""
Write-Host "Files in Input folder:"
Get-ChildItem $input | ForEach-Object { Write-Host "  - $($_.Name)" }
