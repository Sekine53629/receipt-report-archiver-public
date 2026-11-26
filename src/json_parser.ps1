# ========================================
# JSON Parser for Receipt Report Archiver
# ========================================

param(
    [Parameter(Mandatory=$true)]
    [string]$ConfigPath,

    [Parameter(Mandatory=$false)]
    [string]$Key
)

# JSONファイル読み込み
if (-not (Test-Path $ConfigPath)) {
    Write-Error "設定ファイルが見つかりません: $ConfigPath"
    exit 1
}

try {
    $config = Get-Content -Path $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
} catch {
    Write-Error "JSON解析エラー: $_"
    exit 1
}

# キー指定がない場合は全体を出力
if ([string]::IsNullOrEmpty($Key)) {
    $config | ConvertTo-Json -Depth 10
    exit 0
}

# ドット記法でキーを解析 (例: "network.server_ip")
$keys = $Key -split '\.'
$value = $config

foreach ($k in $keys) {
    if ($null -eq $value) {
        Write-Error "キーが見つかりません: $Key"
        exit 1
    }

    # 配列要素へのアクセス (例: "file_patterns.receipt[0]")
    if ($k -match '(.+)\[(\d+)\]') {
        $arrayKey = $Matches[1]
        $index = [int]$Matches[2]
        $value = $value.$arrayKey[$index]
    } else {
        $value = $value.$k
    }
}

# 値を出力
if ($null -eq $value) {
    Write-Error "キーが見つかりません: $Key"
    exit 1
}

# 配列の場合はカンマ区切りで出力
if ($value -is [System.Array]) {
    Write-Output ($value -join ',')
} else {
    Write-Output $value
}

exit 0
