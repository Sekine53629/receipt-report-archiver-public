# ========================================
# Full Connection Test Script v1.0
# PowerShell version for Japanese path support
# ========================================

param(
    [string]$ConfigPath = "$PSScriptRoot\..\config\config.json"
)

# Set UTF-8 encoding
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host ""
Write-Host "========================================"
Write-Host "  Network Storage Connection Test (Full)"
Write-Host "========================================"
Write-Host ""

# Load config.json
if (-not (Test-Path $ConfigPath)) {
    Write-Host "[ERROR] Config file not found: $ConfigPath" -ForegroundColor Red
    exit 1
}

$config = Get-Content $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json

# Display settings
Write-Host "[Settings from config.json]"
Write-Host "  Server IP:    $($config.network.server_ip)"
Write-Host "  Volume:       $($config.network.path_structure.volume)"
Write-Host "  Division:     $($config.network.path_structure.division)"
Write-Host "  Department:   $($config.network.path_structure.department)"
Write-Host "  Section:      $($config.network.path_structure.section)"
Write-Host "  Store Prefix: $($config.network.path_structure.store_prefix)"
Write-Host "  Full Path:    $($config.network.server_share)"
Write-Host "  Use Credentials: $($config.network.credentials.use_credentials)"
if ($config.network.credentials.use_credentials) {
    Write-Host "  Username:     $($config.network.credentials.username)"
}
Write-Host ""

$serverIP = $config.network.server_ip
$serverShare = $config.network.server_share
$useCredentials = $config.network.credentials.use_credentials
$username = $config.network.credentials.username
$password = $config.network.credentials.password_encrypted

$results = @{
    Ping = "PENDING"
    SMB = "PENDING"
    FullPath = "PENDING"
    Read = "PENDING"
    Write = "PENDING"
}

# ========================================
# Test 1: Ping Test
# ========================================
Write-Host "----------------------------------------"
Write-Host "Test 1: Ping Connection Test"
Write-Host "----------------------------------------"

$ping = Test-Connection -ComputerName $serverIP -Count 4 -ErrorAction SilentlyContinue

if ($ping) {
    Write-Host "[PASS] Server $serverIP is reachable" -ForegroundColor Green
    $avgTime = ($ping | Measure-Object -Property ResponseTime -Average).Average
    Write-Host "       Average response time: $([math]::Round($avgTime, 2)) ms"
    $results.Ping = "PASS"
} else {
    Write-Host "[FAIL] Cannot reach server $serverIP" -ForegroundColor Red
    Write-Host "       Possible causes: VPN not connected, Network issue"
    $results.Ping = "FAIL"
}
Write-Host ""

# ========================================
# Test 2: SMB Share Connection (Volume level)
# ========================================
Write-Host "----------------------------------------"
Write-Host "Test 2: SMB Share Connection Test"
Write-Host "----------------------------------------"

if ($results.Ping -eq "FAIL") {
    Write-Host "[SKIP] Ping failed, skipping SMB test" -ForegroundColor Yellow
    $results.SMB = "SKIP"
} else {
    $volumePath = "\\$serverIP\$($config.network.path_structure.volume)"
    Write-Host "Testing: $volumePath"

    # Disconnect existing connection
    net use $volumePath /delete /yes 2>$null | Out-Null

    if ($useCredentials -and $username -and $password) {
        Write-Host "Using credentials: $username"
        $netResult = net use $volumePath /user:$username $password 2>&1
    } else {
        $netResult = net use $volumePath 2>&1
    }

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[PASS] SMB connection successful" -ForegroundColor Green
        $results.SMB = "PASS"
    } else {
        Write-Host "[FAIL] SMB connection failed" -ForegroundColor Red
        Write-Host "       $netResult"
        $results.SMB = "FAIL"
    }
}
Write-Host ""

# ========================================
# Test 3: Full Path Access Test
# ========================================
Write-Host "----------------------------------------"
Write-Host "Test 3: Full Path Access Test"
Write-Host "----------------------------------------"

if ($results.SMB -ne "PASS") {
    Write-Host "[SKIP] SMB connection failed, skipping full path test" -ForegroundColor Yellow
    $results.FullPath = "SKIP"
} else {
    Write-Host "Testing: $serverShare"

    if (Test-Path $serverShare) {
        Write-Host "[PASS] Full path is accessible" -ForegroundColor Green
        $results.FullPath = "PASS"

        # Show folder contents
        Write-Host ""
        Write-Host "Folder contents:"
        Get-ChildItem $serverShare | Format-Table Name, LastWriteTime, Length -AutoSize
    } else {
        Write-Host "[FAIL] Full path not accessible" -ForegroundColor Red
        $results.FullPath = "FAIL"

        # Check intermediate paths
        Write-Host ""
        Write-Host "Checking intermediate paths..."
        $basePath = "\\$serverIP\$($config.network.path_structure.volume)"
        $paths = @(
            $basePath,
            "$basePath\$($config.network.path_structure.division)",
            "$basePath\$($config.network.path_structure.division)\$($config.network.path_structure.department)",
            "$basePath\$($config.network.path_structure.division)\$($config.network.path_structure.department)\$($config.network.path_structure.section)"
        )

        foreach ($p in $paths) {
            if (Test-Path $p) {
                Write-Host "  [OK] $p" -ForegroundColor Green
            } else {
                Write-Host "  [NG] $p" -ForegroundColor Red
                break
            }
        }
    }
}
Write-Host ""

# ========================================
# Test 4: Read Permission Test
# ========================================
Write-Host "----------------------------------------"
Write-Host "Test 4: Read Permission Test"
Write-Host "----------------------------------------"

if ($results.FullPath -ne "PASS") {
    Write-Host "[SKIP] Full path not accessible, skipping read test" -ForegroundColor Yellow
    $results.Read = "SKIP"
} else {
    try {
        $items = Get-ChildItem $serverShare -ErrorAction Stop
        Write-Host "[PASS] Read permission OK ($($items.Count) items found)" -ForegroundColor Green
        $results.Read = "PASS"
    } catch {
        Write-Host "[FAIL] Cannot read folder contents" -ForegroundColor Red
        Write-Host "       $($_.Exception.Message)"
        $results.Read = "FAIL"
    }
}
Write-Host ""

# ========================================
# Test 5: Write Permission Test
# ========================================
Write-Host "----------------------------------------"
Write-Host "Test 5: Write Permission Test"
Write-Host "----------------------------------------"

if ($results.Read -ne "PASS") {
    Write-Host "[SKIP] Read failed, skipping write test" -ForegroundColor Yellow
    $results.Write = "SKIP"
} else {
    $testFile = Join-Path $serverShare "test_write_$(Get-Random).tmp"
    try {
        "test" | Out-File $testFile -Encoding UTF8 -ErrorAction Stop
        Remove-Item $testFile -ErrorAction SilentlyContinue
        Write-Host "[PASS] Write permission OK" -ForegroundColor Green
        $results.Write = "PASS"
    } catch {
        Write-Host "[FAIL] Cannot write to folder" -ForegroundColor Red
        Write-Host "       $($_.Exception.Message)"
        $results.Write = "FAIL"
    }
}
Write-Host ""

# ========================================
# Summary
# ========================================
Write-Host "========================================"
Write-Host "  Test Results Summary"
Write-Host "========================================"
Write-Host ""
Write-Host "  1. Ping:       $($results.Ping)"
Write-Host "  2. SMB:        $($results.SMB)"
Write-Host "  3. Full Path:  $($results.FullPath)"
Write-Host "  4. Read:       $($results.Read)"
Write-Host "  5. Write:      $($results.Write)"
Write-Host ""

$allPass = ($results.Values | Where-Object { $_ -eq "PASS" }).Count -eq 5

if ($allPass) {
    Write-Host "[SUCCESS] All tests passed! System is ready." -ForegroundColor Green
} elseif ($results.Ping -eq "PASS" -and $results.SMB -eq "PASS") {
    Write-Host "[PARTIAL] Connection OK, but some tests failed." -ForegroundColor Yellow
} else {
    Write-Host "[FAIL] Connection tests failed. Check settings." -ForegroundColor Red
}

Write-Host ""
Write-Host "========================================"
Write-Host ""

Read-Host "Press Enter to exit"
