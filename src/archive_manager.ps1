# Archive Manager v1.0
# Input -> レセコン / ネットワークストレージ人間用 / ネットワークストレージシステム用

param(
    [switch]$Execute,
    [switch]$Preview
)

# Paths
$desktop = [Environment]::GetFolderPath('Desktop')
$InputFolder = Join-Path $desktop "Input"
$ResekonFolder = Join-Path $desktop "レセコン"
$NetworkHumanFolder = Join-Path $desktop "ネットワークストレージ人間用"
$NetworkSystemFolder = Join-Path $desktop "ネットワークストレージシステム用"

# Load config
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$cfgFile = "$ScriptDir\..\config\config.json"
$StoreCode = "0000001"
$StoreName = "test"

if (Test-Path $cfgFile) {
    $cfg = Get-Content $cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $StoreCode = $cfg.network.path_structure.store_prefix -replace '_.*', ''
    $StoreName = $cfg.store.store_name
}

# Save Execute flag before importing (dot-sourcing resets params)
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

# Process files
function Process-Archive {
    param([bool]$doExecute)

    Write-Host ""
    Write-Host "========================================"
    if ($doExecute) {
        Write-Host "  Archive Manager - EXECUTE"
    } else {
        Write-Host "  Archive Manager - Preview"
    }
    Write-Host "========================================"
    Write-Host ""
    Write-Host "Input:  $InputFolder"
    Write-Host "Store:  $StoreCode - $StoreName"
    Write-Host ""

    # Check input folder
    if (-not (Test-Path $InputFolder)) {
        Write-Host "[ERROR] Input folder not found"
        return
    }

    $files = Get-ChildItem -Path $InputFolder -File | Where-Object { $_.Extension -match '\.(pdf|csv|PDF|CSV)$' }
    Write-Host "Files found: $($files.Count)"
    Write-Host ""

    $successCount = 0
    $skipCount = 0
    $errorCount = 0

    foreach ($file in $files) {
        Write-Host "----------------------------------------"
        Write-Host "File: $($file.Name)"

        # Parse filename
        $p = Parse-ReceiptFileName -fn $file.Name

        if (-not $p.Valid) {
            Write-Host "  [SKIP] Cannot parse filename"
            $skipCount++
            continue
        }

        # Generate new filename
        $newName = Get-NewFileName -p $p -sc $StoreCode -sn $StoreName
        Write-Host "  NewName: $newName"

        # Get fiscal period
        $fiscal = Get-FiscalPeriod -year $p.DispYr -month $p.DispMo
        $categoryFolder = Get-CategoryFolder -docId $p.DocId

        Write-Host "  Period: $($fiscal.FiscalYear)$($fiscal.Semester)_$($fiscal.SemesterLabel)"
        Write-Host "  Category: $categoryFolder"

        # Build destination paths
        # レセコン: flat structure with renamed file
        $resekonDest = Join-Path $ResekonFolder $newName

        # ネットワークストレージ人間用: 年度/半期/月/カテゴリ
        $humanPath = Join-Path $NetworkHumanFolder "$($fiscal.FiscalYear)$($fiscal.Semester)_$($fiscal.SemesterLabel)"
        $humanPath = Join-Path $humanPath $fiscal.YearMonth
        $humanPath = Join-Path $humanPath $categoryFolder
        $humanDest = Join-Path $humanPath $newName

        # ネットワークストレージシステム用: original filename
        $systemDest = Join-Path $NetworkSystemFolder $file.Name

        Write-Host "  -> レセコン: $newName"
        Write-Host "  -> ネットワークストレージ人間用: .../$($fiscal.FiscalYear)$($fiscal.Semester)/$($fiscal.YearMonth)/$categoryFolder/"
        Write-Host "  -> ネットワークストレージシステム用: $($file.Name)"

        if ($doExecute) {
            try {
                # Create directories if needed
                $humanDir = Split-Path $humanDest -Parent
                if (-not (Test-Path $humanDir)) {
                    New-Item -ItemType Directory -Path $humanDir -Force | Out-Null
                }

                # Copy to レセコン (renamed)
                Copy-Item -Path $file.FullName -Destination $resekonDest -Force

                # Copy to ネットワークストレージ人間用 (renamed, in folder structure)
                Copy-Item -Path $file.FullName -Destination $humanDest -Force

                # Copy to ネットワークストレージシステム用 (original name)
                Copy-Item -Path $file.FullName -Destination $systemDest -Force

                Write-Host "  [OK] Archived to 3 destinations"
                $successCount++
            } catch {
                Write-Host "  [ERROR] $($_.Exception.Message)"
                $errorCount++
            }
        } else {
            Write-Host "  [Preview] Would archive to 3 destinations"
            $successCount++
        }
        Write-Host ""
    }

    Write-Host "========================================"
    Write-Host "  Results"
    Write-Host "========================================"
    if ($doExecute) {
        Write-Host "  Archived: $successCount"
    } else {
        Write-Host "  Will archive: $successCount"
    }
    Write-Host "  Skipped: $skipCount"
    Write-Host "  Errors:  $errorCount"
    Write-Host "========================================"
}

# Main
Process-Archive -doExecute $doExecute
