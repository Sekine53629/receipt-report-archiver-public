# Recursive Archive Manager v1.0
# Recursively scans folders, extracts ZIPs, and archives to 3-folder system

param(
    [string]$SourceFolder,
    [switch]$Execute,
    [switch]$Preview
)

# Load config from RDAS user_config format
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigDir = Join-Path $ScriptDir "config"
$UserConfigFile = Join-Path $ConfigDir "user_config.json"
$TempExtractFolder = Join-Path $env:TEMP "ReceiptArchive_Extract"

# Default values
$StoreCode = "0000001"
$StoreName = "test"
$InputFolder = "C:\ReceiptReports"
$OutputRoot = [Environment]::GetFolderPath('Desktop')
$NetworkSystemFolder = Join-Path $OutputRoot ".receipt_archive"
$DirectoryStructure = "gyomu"

# Load user config (RDAS user_config format)
if (Test-Path $UserConfigFile) {
    try {
        $cfg = Get-Content $UserConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $StoreCode = $cfg.store_code_full
        $StoreName = $cfg.store_name
        $InputFolder = $cfg.input_folder
        $OutputRoot = $cfg.output_root
        $NetworkSystemFolder = $cfg.output_network_system
        $DirectoryStructure = $cfg.directory_structure
    } catch {
        Write-Host "[WARN] 設定ファイルの読み込みに失敗。デフォルト値を使用します。" -ForegroundColor Yellow
    }
}

# Save Execute flag before importing
$doExecute = $Execute.IsPresent

# Import file_renamer3 functions
. "$ScriptDir\file_renamer3.ps1" -FileName "dummy" 2>$null

# Get fiscal period info
function Get-FiscalPeriod {
    param([int]$year, [int]$month)

    # H1: 2-7月, H2: 8-1月
    if ($month -ge 2 -and $month -le 7) {
        $fiscalYear = $year
        $semester = "H1"
        $semesterLabel = "上期"
    } else {
        if ($month -eq 1) {
            $fiscalYear = $year - 1
        } else {
            $fiscalYear = $year
        }
        $semester = "H2"
        $semesterLabel = "下期"
    }

    return @{
        FiscalYear = $fiscalYear
        Semester = $semester
        SemesterLabel = $semesterLabel
        YearMonth = "{0:D4}{1:D2}" -f $year, $month
    }
}

# Get document category folder
function Get-CategoryFolder {
    param([string]$docId)

    $categories = @{
        # レセプト関連
        "pjry" = "01_レセプト"
        "hasp" = "01_レセプト"
        "uasp" = "01_レセプト"
        "kasp" = "01_レセプト"
        "hjry" = "01_レセプト"
        # 請求確定
        "fixf" = "02_請求確定状況"
        # 振込
        "fmei" = "03_振込額明細"
        "fggk" = "03_振込額明細"
        "tgft" = "08_振込通知書"
        # 増減点
        "zogn" = "04_増減点連絡書"
        # 返戻
        "henr" = "05_返戻内訳書"
        # 突合
        "shst" = "06_突合点検結果"
        "tttr" = "06_突合点検結果"
        # 資格確認
        "skkg" = "07_資格確認結果"
        "skks" = "07_資格確認結果"
        "edbn" = "07_資格確認結果"
        # 再審査
        "sast" = "10_過誤再審査"
        "sakr" = "10_過誤再審査"
        # その他
        "chng" = "99_その他"
        "dskr" = "12_電子証明書領収書"
        "hsst" = "11_支払調書"
        "uket" = "99_その他"
        "rrbs" = "99_その他"
    }

    if ($categories.ContainsKey($docId)) {
        return $categories[$docId]
    }
    return "99_その他"
}

# Calculate SHA256 hash
function Get-FileHash256 {
    param([string]$filePath)

    try {
        $hash = Get-FileHash -Path $filePath -Algorithm SHA256
        return $hash.Hash
    } catch {
        return $null
    }
}

# Check if file already archived (by hash)
$processedHashes = @{}

function Is-FileAlreadyProcessed {
    param([string]$filePath)

    $hash = Get-FileHash256 -filePath $filePath
    if (-not $hash) { return $false }

    if ($processedHashes.ContainsKey($hash)) {
        return $true
    }

    $processedHashes[$hash] = $filePath
    return $false
}

# Extract ZIP file to temp folder
function Extract-ZipFile {
    param([string]$zipPath)

    $extractPath = Join-Path $TempExtractFolder ([IO.Path]::GetFileNameWithoutExtension($zipPath))

    try {
        # Create extraction folder
        if (Test-Path $extractPath) {
            Remove-Item -Path $extractPath -Recurse -Force -ErrorAction SilentlyContinue
        }
        New-Item -ItemType Directory -Path $extractPath -Force | Out-Null

        # Extract ZIP
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractPath)

        Write-Host "  [EXTRACT] $([IO.Path]::GetFileName($zipPath)) -> $extractPath"
        return $extractPath
    } catch {
        Write-Host "  [ERROR] Failed to extract ZIP: $($_.Exception.Message)"
        return $null
    }
}

# Archive single file
function Archive-SingleFile {
    param(
        [string]$filePath,
        [bool]$doExecute,
        [ref]$stats
    )

    $fileName = [IO.Path]::GetFileName($filePath)

    # Check if already processed
    if (Is-FileAlreadyProcessed -filePath $filePath) {
        Write-Host "  [SKIP] Duplicate (already processed): $fileName"
        $stats.Value.SkipCount++
        return
    }

    # Parse filename
    $p = Parse-ReceiptFileName -fn $fileName

    if (-not $p.Valid) {
        Write-Host "  [SKIP] Cannot parse: $fileName"
        $stats.Value.SkipCount++
        return
    }

    # Generate new filename
    $newName = Get-NewFileName -p $p -sc $StoreCode -sn $StoreName
    Write-Host "  [FILE] $fileName"
    Write-Host "      -> $newName"

    # Build destination paths using RDAS logic
    # 業務連絡タイプ (gyomu) or 決算期タイプ (kessan)
    if ($DirectoryStructure -eq "kessan") {
        # 決算期タイプ: 2024H1_上期/202402/カテゴリ/支払機関
        $fiscal = Get-FiscalPeriod -year $p.DispYr -month $p.DispMo
        $categoryFolder = Get-CategoryFolder -docId $p.DocId
        $payerFolder = switch ($p.PayerCd) {
            "1" { "01_社保" }
            "2" { "02_国保" }
            "3" { "03_労災" }
            default { "99_その他" }
        }

        $periodFolder = "$($fiscal.FiscalYear)$($fiscal.Semester)_$($fiscal.SemesterLabel)"
        $yearMonthFolder = $fiscal.YearMonth
        $humanPath = Join-Path $OutputRoot (Join-Path $periodFolder (Join-Path $yearMonthFolder (Join-Path $categoryFolder $payerFolder)))
    } else {
        # 業務連絡タイプ: 令和6年/1月/01_社保
        $reiwaStart = 2019
        if ($p.DispYr -ge $reiwaStart) {
            $era = "令和"
            $eraYear = $p.DispYr - $reiwaStart + 1
        } else {
            $era = "平成"
            $eraYear = $p.DispYr - 1988
        }
        $yearFolder = "$era$eraYear年"
        $monthFolder = "$($p.DispMo)月"
        $payerFolder = switch ($p.PayerCd) {
            "1" { "01_社保" }
            "2" { "02_国保" }
            "3" { "03_労災" }
            default { "99_その他" }
        }

        $humanPath = Join-Path $OutputRoot (Join-Path $yearFolder (Join-Path $monthFolder $payerFolder))
    }

    $humanDest = Join-Path $humanPath $newName
    $systemDest = Join-Path $NetworkSystemFolder $fileName

    if ($doExecute) {
        try {
            # Create directories if needed
            $humanDir = Split-Path $humanDest -Parent
            if (-not (Test-Path $humanDir)) {
                New-Item -ItemType Directory -Path $humanDir -Force | Out-Null
            }

            # Copy to 人間用 (renamed, in folder structure)
            Copy-Item -Path $filePath -Destination $humanDest -Force

            # Copy to システム用 (original name)
            Copy-Item -Path $filePath -Destination $systemDest -Force

            Write-Host "      [OK] Archived to 2 destinations"
            $stats.Value.SuccessCount++
        } catch {
            Write-Host "      [ERROR] $($_.Exception.Message)"
            $stats.Value.ErrorCount++
        }
    } else {
        Write-Host "      [Preview] Would archive to 2 destinations"
        $stats.Value.SuccessCount++
    }
}

# Process files recursively
function Process-RecursiveFolder {
    param(
        [string]$folder,
        [bool]$doExecute,
        [ref]$stats
    )

    Write-Host ""
    Write-Host "  [SCAN] $folder"

    # Process ZIP files first
    $zipFiles = Get-ChildItem -Path $folder -Filter "*.zip" -File -ErrorAction SilentlyContinue
    foreach ($zip in $zipFiles) {
        Write-Host ""
        Write-Host "  [ZIP] Found: $($zip.Name)"

        # Extract ZIP
        $extractPath = Extract-ZipFile -zipPath $zip.FullName
        if ($extractPath) {
            # Process extracted files recursively
            Process-RecursiveFolder -folder $extractPath -doExecute $doExecute -stats $stats

            # Cleanup temp extraction folder
            try {
                Remove-Item -Path $extractPath -Recurse -Force -ErrorAction SilentlyContinue
            } catch {
                Write-Host "  [WARN] Could not clean up temp folder: $extractPath"
            }
        }
    }

    # Process PDF/CSV files in current folder
    $files = Get-ChildItem -Path $folder -File -ErrorAction SilentlyContinue |
             Where-Object { $_.Extension -match '\.(pdf|csv|PDF|CSV)$' }

    foreach ($file in $files) {
        Archive-SingleFile -filePath $file.FullName -doExecute $doExecute -stats $stats
    }

    # Process subfolders recursively
    $subfolders = Get-ChildItem -Path $folder -Directory -ErrorAction SilentlyContinue
    foreach ($subfolder in $subfolders) {
        Process-RecursiveFolder -folder $subfolder.FullName -doExecute $doExecute -stats $stats
    }
}

# Main execution
function Start-RecursiveArchive {
    param([bool]$doExecute)

    Write-Host ""
    Write-Host "========================================"
    if ($doExecute) {
        Write-Host "  Recursive Archive Manager - EXECUTE"
    } else {
        Write-Host "  Recursive Archive Manager - Preview"
    }
    Write-Host "========================================"
    Write-Host ""

    # Determine source folder
    $source = $SourceFolder
    if (-not $source) {
        $source = $InputFolder
    }

    if (-not (Test-Path $source)) {
        Write-Host "[ERROR] Source folder not found: $source"
        Write-Host "[INFO] 設定値: $InputFolder" -ForegroundColor Yellow
        return
    }

    Write-Host "Source: $source"
    Write-Host "Store:  $StoreCode - $StoreName"
    Write-Host "Structure: $DirectoryStructure"
    Write-Host ""
    Write-Host "Destinations:"
    Write-Host "  1. 人間用:      $OutputRoot"
    Write-Host "  2. システム用:  $NetworkSystemFolder"
    Write-Host ""
    Write-Host "Scanning recursively (including ZIP extraction)..."
    Write-Host ""

    # Create temp extraction folder
    if (-not (Test-Path $TempExtractFolder)) {
        New-Item -ItemType Directory -Path $TempExtractFolder -Force | Out-Null
    }

    # Initialize statistics
    $stats = @{
        SuccessCount = 0
        SkipCount = 0
        ErrorCount = 0
    }

    # Process recursively
    Process-RecursiveFolder -folder $source -doExecute $doExecute -stats ([ref]$stats)

    # Cleanup temp folder
    if (Test-Path $TempExtractFolder) {
        try {
            Remove-Item -Path $TempExtractFolder -Recurse -Force -ErrorAction SilentlyContinue
        } catch {
            Write-Host ""
            Write-Host "[WARN] Could not clean up temp folder: $TempExtractFolder"
        }
    }

    # Display results
    Write-Host ""
    Write-Host "========================================"
    Write-Host "  Results"
    Write-Host "========================================"
    if ($doExecute) {
        Write-Host "  Archived: $($stats.SuccessCount)"
    } else {
        Write-Host "  Will archive: $($stats.SuccessCount)"
    }
    Write-Host "  Skipped: $($stats.SkipCount)"
    Write-Host "  Errors:  $($stats.ErrorCount)"
    Write-Host "========================================"
    Write-Host ""
}

# Main
Start-RecursiveArchive -doExecute $doExecute
