# Create ZIP from temp copy
$Version = "1.0.0"
$deployRoot = Join-Path (Split-Path -Parent $PSScriptRoot) "deploy"
$deployDir = Join-Path $deployRoot "RDAS_v$Version"
$tempDir = Join-Path $deployRoot "temp_rdas"
$zipFile = Join-Path $deployRoot "RDAS_v$Version.zip"

# Cleanup
if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force }
if (Test-Path $zipFile) { Remove-Item $zipFile -Force }

# Create temp folder
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

# Copy files
Copy-Item (Join-Path $deployDir "rdas_cli.ps1") $tempDir
Copy-Item (Join-Path $deployDir "start_rdas.bat") $tempDir

# Read and write README with UTF-8 BOM
$readme = Get-Content (Join-Path $deployDir "README.txt") -Encoding UTF8 -Raw
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText((Join-Path $tempDir "README.txt"), $readme, $utf8Bom)

# Create ZIP
Compress-Archive -Path "$tempDir\*" -DestinationPath $zipFile -Force

# Cleanup temp
Remove-Item $tempDir -Recurse -Force

# Show result
Write-Host ""
Write-Host "ZIP created:" -ForegroundColor Green
Get-Item $zipFile | Select-Object Name, Length, LastWriteTime | Format-List
