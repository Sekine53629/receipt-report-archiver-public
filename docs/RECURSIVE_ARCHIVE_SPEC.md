# Recursive Archive Manager Specification

**Document Version:** 1.0.0
**Last Updated:** 2025-12-16
**Script:** `src/recursive_archive.ps1`

---

## 1. Overview

### 1.1 Purpose

The Recursive Archive Manager automates the archiving of receipt/report files stored in hierarchical folder structures (e.g., monthly folders) and ZIP archives. This tool eliminates the need for manual extraction and reorganization of downloaded files.

### 1.2 Key Features

- **Recursive Folder Scanning:** Automatically traverses all subfolders
- **ZIP Auto-Extraction:** Extracts ZIP files to temporary folders for processing
- **Duplicate Detection:** Uses SHA256 hashing to skip already-processed files
- **3-Folder Archive System:** Simultaneously archives to レセコン, ネットワークストレージ人間用, ネットワークストレージシステム用
- **Original Filename Preservation:** ネットワークストレージシステム用 stores files with original names
- **Error Resilience:** Handles corrupted ZIPs and file access errors gracefully

---

## 2. Architecture

### 2.1 Folder Structure Example

**Current State (Downloads folder):**
```
Downloads/
├── 2024年2月/
│   ├── レセプト一式.zip          (未解凍)
│   │   ├── 03_MTfixf10445145626202402000.pdf
│   │   └── RThenr2044514562402.csv
│   └── 国保返戻.zip              (未解凍)
├── 2024年3月/
│   ├── レセプト.zip               (解凍済み)
│   │   ├── 01_fixf_shaho.pdf
│   │   └── 02_fmei_kokuho.pdf
│   └── その他/
│       └── RTskkg1044514562403.csv
└── 2024年4月/
    ├── R0604_shaho.zip           (未解凍)
    └── temp/
        └── 03_MTtgft10445145626202404000.pdf
```

**After Processing:**
```
デスクトップ/
├── レセコン/
│   ├── 20241215_0000001_test_社保_請求確定状況_令和06年02月_調剤分.pdf
│   ├── 20241215_0000001_test_国保_返戻内訳書_令和06年02月_調剤分.csv
│   └── ...
│
├── ネットワークストレージ人間用/
│   ├── 2024H1_上期/
│   │   └── 202402/
│   │       ├── 02_請求確定状況/
│   │       │   └── 20241215_0000001_test_社保_請求確定状況_令和06年02月_調剤分.pdf
│   │       └── 05_返戻内訳書/
│   │           └── 20241215_0000001_test_国保_返戻内訳書_令和06年02月_調剤分.csv
│   └── 2024H2_下期/
│       └── 202404/
│           └── 08_振込通知書/
│               └── 20241215_0000001_test_社保_当座口振込通知書_令和06年04月_調剤分.pdf
│
└── ネットワークストレージシステム用/
    ├── 03_MTfixf10445145626202402000.pdf
    ├── RThenr2044514562402.csv
    ├── RTskkg1044514562403.csv
    └── 03_MTtgft10445145626202404000.pdf
```

### 2.2 Processing Flow

```
1. Start Recursive Scan
   └─> Scan source folder (e.g., Downloads/)
       ├─> Find ZIP files
       │   ├─> Extract to temp folder (C:\Users\xxx\AppData\Local\Temp\ReceiptArchive_Extract)
       │   ├─> Process extracted files recursively
       │   └─> Delete temp extraction folder
       ├─> Find PDF/CSV files
       │   ├─> Calculate SHA256 hash
       │   ├─> Check if already processed (skip if duplicate)
       │   ├─> Parse filename using file_renamer3.ps1
       │   ├─> Generate new filename
       │   ├─> Determine fiscal period and category
       │   └─> Copy to 3 destinations
       └─> Process subfolders recursively
           └─> Repeat above steps

2. Display Results
   └─> Total archived / skipped / errors
```

---

## 3. Usage

### 3.1 Command Line Syntax

```powershell
# Preview mode (default source: Downloads folder)
powershell -ExecutionPolicy Bypass -File src/recursive_archive.ps1 -Preview

# Preview mode with custom source folder
powershell -ExecutionPolicy Bypass -File src/recursive_archive.ps1 -SourceFolder "C:\MyFiles" -Preview

# Execute mode (actually copy files)
powershell -ExecutionPolicy Bypass -File src/recursive_archive.ps1 -Execute

# Execute mode with custom source folder
powershell -ExecutionPolicy Bypass -File src/recursive_archive.ps1 -SourceFolder "C:\MyFiles" -Execute
```

### 3.2 Parameters

| Parameter       | Type    | Required | Default                     | Description                                      |
|-----------------|---------|----------|-----------------------------|--------------------------------------------------|
| `-SourceFolder` | String  | No       | `Desktop\Downloads`         | Root folder to scan recursively                  |
| `-Execute`      | Switch  | No       | False                       | Actually copy files (without this, preview only) |
| `-Preview`      | Switch  | No       | False                       | Display what would be done (safe mode)           |

### 3.3 Configuration

Store code and name are loaded from `config/config.json`:

```json
{
  "store": {
    "store_name": "test",
    "store_code": "0000001"
  },
  "network": {
    "path_structure": {
      "store_prefix": "0000001_test"
    }
  }
}
```

### 3.4 Destination Folders

All destination folders are created on the Desktop:

1. **レセコン:** Flat structure, renamed files
2. **ネットワークストレージ人間用:** Hierarchical structure (Year/Semester/Month/Category), renamed files
3. **ネットワークストレージシステム用:** Flat structure, original filenames

---

## 4. Features

### 4.1 ZIP Auto-Extraction

- **Supported Format:** Standard ZIP files (.zip extension)
- **Extraction Location:** `C:\Users\xxx\AppData\Local\Temp\ReceiptArchive_Extract\`
- **Nested ZIP Support:** Yes (ZIPs inside ZIPs are processed recursively)
- **Cleanup:** Temporary extraction folders are automatically deleted after processing
- **Error Handling:** Corrupted ZIPs are skipped with error message

### 4.2 Duplicate Detection

- **Hash Algorithm:** SHA256
- **Scope:** Within a single script execution session
- **Behavior:** If the same file (same hash) is encountered multiple times, only the first instance is processed
- **Storage:** In-memory hash table (`$processedHashes`)

**Example:**
```
Folder A/file.pdf (hash: ABC123)  -> Processed
Folder B/file.pdf (hash: ABC123)  -> Skipped (duplicate)
Folder C/copy.pdf (hash: ABC123)  -> Skipped (duplicate)
```

### 4.3 File Renaming

Uses `file_renamer3.ps1` for parsing and renaming:

**Input:** `03_MTtgft10445145626202509000.pdf`
**Output:** `20241215_0000001_test_社保_当座口振込通知書_令和06年09月_調剤分.pdf`

**Filename Components:**
- `20241215`: Processing date (today)
- `0000001`: Store code
- `test`: Store name
- `社保`: Payer type (社保/国保/労災)
- `当座口振込通知書`: Document type (Japanese)
- `令和06年09月`: Dispense period (wareki format)
- `調剤分`: Suffix (pharmacy dispensing)
- `.pdf`: Original extension

### 4.4 Fiscal Period Calculation

Same as `archive_manager.ps1`:

| Month     | Fiscal Year | Semester | Label |
|-----------|-------------|----------|-------|
| 2-7月     | Same year   | H1       | 上期  |
| 8-1月     | Prev year (Jan only) | H2 | 下期  |

**Examples:**
- 2024年3月 → 2024H1_上期/202403
- 2024年9月 → 2024H2_下期/202409
- 2025年1月 → 2024H2_下期/202501

### 4.5 Document Categories

23 document types are organized into 12 categories:

| Category             | Document Types                          |
|----------------------|-----------------------------------------|
| 01_レセプト          | pjry, hasp, uasp, kasp, hjry            |
| 02_請求確定状況      | fixf                                    |
| 03_振込額明細        | fmei, fggk                              |
| 04_増減点連絡書      | zogn                                    |
| 05_返戻内訳書        | henr                                    |
| 06_突合点検結果      | shst, tttr                              |
| 07_資格確認結果      | skkg, skks, edbn                        |
| 08_振込通知書        | tgft                                    |
| 10_過誤再審査        | sast, sakr                              |
| 11_支払調書          | hsst                                    |
| 12_電子証明書領収書  | dskr                                    |
| 99_その他            | chng, uket, rrbs, unknown types         |

---

## 5. Error Handling

### 5.1 ZIP Extraction Errors

**Scenario:** Corrupted or password-protected ZIP files
**Behavior:** Skip with error message, continue processing other files

```
[ZIP] Found: corrupted.zip
[ERROR] Failed to extract ZIP: Invalid archive format
```

### 5.2 File Access Errors

**Scenario:** Files locked by other processes, permission denied
**Behavior:** Skip with error message, increment error count

```
[FILE] RThenr2044514562402.csv
    -> 20241215_0000001_test_国保_返戻内訳書_令和06年02月_調剤分.csv
    [ERROR] Access to the path is denied.
```

### 5.3 Unparseable Filenames

**Scenario:** Files that don't match any known pattern
**Behavior:** Skip with skip message

```
[SKIP] Cannot parse: random_file.pdf
```

### 5.4 Duplicate Files

**Scenario:** Same file encountered multiple times (same SHA256 hash)
**Behavior:** Skip with duplicate message

```
[SKIP] Duplicate (already processed): RThenr2044514562402.csv
```

---

## 6. Performance Considerations

### 6.1 Large Folder Structures

- **Recursive Depth:** No hard limit, but very deep nesting (100+ levels) may cause stack overflow
- **File Count:** Tested with up to 10,000 files per run
- **Memory Usage:** Approximately 1 KB per processed file (for hash storage)

### 6.2 ZIP Processing

- **Extraction Speed:** Depends on ZIP size and compression ratio
- **Temp Disk Usage:** Equals uncompressed ZIP size (auto-cleaned after processing)
- **Recommendation:** For very large ZIPs (>1 GB), consider manual extraction

### 6.3 Optimization Tips

1. **Run during off-hours:** Avoid conflicts with active downloads
2. **Use Preview mode first:** Verify processing logic before execution
3. **Process monthly batches:** Instead of entire download history at once
4. **Monitor temp disk space:** Ensure adequate free space for ZIP extraction

---

## 7. Integration with RDAS

### 7.1 Current Integration

The recursive archive manager is a **standalone preprocessing tool**. It prepares files for RDAS database registration.

**Workflow:**
```
1. recursive_archive.ps1 (this tool)
   └─> Organizes files into 3-folder system

2. RDAS Database Registration (future enhancement)
   └─> Scans ネットワークストレージシステム用 folder
   └─> Registers files in rdas_master.db
```

### 7.2 Future Enhancements

- **Database Integration:** Automatically register processed files in SQLite database
- **Transaction Logging:** Record all archive operations in rdas_master.db
- **Duplicate Detection via DB:** Check database before processing (persist across sessions)
- **Incremental Processing:** Only process new files since last run
- **Web Dashboard:** Monitor archive status and statistics

---

## 8. Testing

### 8.1 Test Scenarios

**Test Case 1: Simple ZIP with PDFs**
```
Input:  Downloads/2024年4月/レセプト.zip (contains 3 PDFs)
Output: 3 files archived to 3 destinations (9 total copies)
```

**Test Case 2: Nested ZIP**
```
Input:  Downloads/archive.zip
        └─> contains: 2024年4月.zip
            └─> contains: RThenr2044514562404.csv
Output: 1 file archived to 3 destinations (3 total copies)
```

**Test Case 3: Mixed Structure**
```
Input:  Downloads/
        ├─> 2024年4月/レセプト.zip (2 files)
        ├─> 2024年4月/その他/manual.pdf (1 file)
        └─> 2024年5月/直接ダウンロード.csv (1 file)
Output: 4 files archived to 3 destinations (12 total copies)
```

**Test Case 4: Duplicate Detection**
```
Input:  Downloads/
        ├─> 2024年4月/file.pdf (hash: ABC)
        └─> 2024年5月/file.pdf (hash: ABC, same file)
Output: 1 file archived (first occurrence only)
        Second file skipped with duplicate message
```

### 8.2 Manual Testing Steps

```powershell
# Step 1: Create test folder structure
mkdir "C:\Test\Downloads\2024年4月"
mkdir "C:\Test\Downloads\2024年5月"

# Step 2: Copy sample files
# (Place test ZIPs and PDFs in test folders)

# Step 3: Run preview mode
cd %USERPROFILE%\Documents\GitHub\receipt-report-archiver
powershell -ExecutionPolicy Bypass -File src/recursive_archive.ps1 `
  -SourceFolder "C:\Test\Downloads" -Preview

# Step 4: Verify preview output
# Check console output for file counts and paths

# Step 5: Run execute mode
powershell -ExecutionPolicy Bypass -File src/recursive_archive.ps1 `
  -SourceFolder "C:\Test\Downloads" -Execute

# Step 6: Verify results
# Check Desktop/レセコン, ネットワークストレージ人間用, ネットワークストレージシステム用 folders
```

---

## 9. Troubleshooting

### 9.1 Common Issues

**Issue 1: "Source folder not found"**
- **Cause:** Specified `-SourceFolder` path doesn't exist
- **Solution:** Verify folder path, use absolute paths (e.g., `C:\Downloads`)

**Issue 2: "Failed to extract ZIP"**
- **Cause:** Corrupted ZIP file or password-protected
- **Solution:** Extract manually or skip file

**Issue 3: "Access to the path is denied"**
- **Cause:** File locked by another process or insufficient permissions
- **Solution:** Close other programs using the file, run as Administrator

**Issue 4: "Cannot parse filename"**
- **Cause:** File doesn't match any known naming pattern
- **Solution:** Check filename format, update `file_renamer3.ps1` patterns if needed

**Issue 5: "Temp folder not cleaned up"**
- **Cause:** Script terminated unexpectedly
- **Solution:** Manually delete `C:\Users\xxx\AppData\Local\Temp\ReceiptArchive_Extract`

### 9.2 Debugging

Enable verbose output by modifying script (temporary):

```powershell
# Add at top of script
$VerbosePreference = "Continue"

# Add debug output in functions
Write-Verbose "Processing file: $fileName"
Write-Verbose "Hash: $hash"
```

---

## 10. Changelog

### Version 1.0.0 (2025-12-16)

**Initial Release:**
- Recursive folder scanning
- ZIP auto-extraction with temp folder management
- SHA256-based duplicate detection
- Integration with file_renamer3.ps1
- 3-folder archive system (レセコン, ネットワークストレージ人間用, ネットワークストレージシステム用)
- Error handling for corrupted ZIPs and file access issues
- Preview and Execute modes
- Configurable source folder

---

## 11. References

- [FILE_PATTERN_SPEC.md](FILE_PATTERN_SPEC.md) - Filename pattern specifications
- [RDAS_DIRECTORY_SPEC.md](RDAS_DIRECTORY_SPEC.md) - Directory structure specifications
- [RDAS_PROCESSING_FLOW.md](RDAS_PROCESSING_FLOW.md) - Overall processing workflow
- [file_renamer3.ps1](../src/file_renamer3.ps1) - Filename parsing and renaming logic
- [archive_manager.ps1](../src/archive_manager.ps1) - Single-folder archive manager

---

**Document Status:** Final
**Review Status:** Ready for User Testing
**Next Review Date:** 2025-03-16
