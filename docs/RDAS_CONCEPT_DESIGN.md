---
title: RDASコンセプトデザイン
subtitle: Receipt Document Archive System - Concept Design
author: RDAS Project
date: 2025-11-28
version: 1.0.0
---

\newpage

# 目次

1. [システム概要](#1-システム概要)
2. [アーキテクチャ設計](#2-アーキテクチャ設計)
3. [配置パターン比較](#3-配置パターン比較)
4. [データフロー設計](#4-データフロー設計)
5. [機能設計](#5-機能設計)
6. [セキュリティ設計](#6-セキュリティ設計)
7. [運用設計](#7-運用設計)
8. [拡張性設計](#8-拡張性設計)

\newpage

---

# 1. システム概要

## 1.1 RDAS（Receipt Document Archive System）とは

### システムの目的
帳票アーカイブ業務（年間50時間/店舗）の**60%自動化**を実現し、以下を達成する：

1. **業務効率化**: 手作業30時間/年削減（全店舗で7.5人分の工数削減）
2. **品質向上**: ファイル名標準化・フォルダ分類の自動化により、ヒューマンエラーを排除
3. **法令対応**: 電帳法対象3種類（dskr, tgft, hsst）のBox自動アップロード・7年保管設定
4. **作業の標準化**: 属人化を排除し、誰でも同じ品質で作業可能

### システムのスコープ

#### 自動化対象（RDASが処理）
- **Z工程**: ネットワークストレージ整理（リネーム・フォルダ分類・移動）
- **ファイルコピー**: フロー分岐判定・自動コピー
- **B工程**: Box電帳法アップロード（3種類のみ）

#### 手作業（店舗スタッフが実施）
- **O工程**: オンライン請求システムからダウンロード
- **R工程**: レセコンで受信・確認
- **S→PHA工程**: 基幹システム手動取り込み
- **P→RC工程**: 紙印刷・保管庫格納

### 対象帳票
- **Z工程対象**: 29種類（社保帳票のみ）
- **Box対象**: 3種類（dskr, tgft(PDF), hsst）
- **RDAS対象外**: 返戻4種類（フローC） + 印刷5種類（フローF）

---

## 1.2 システムアーキテクチャの選択肢

### 配置パターンA: レセコンPC配置
```
┌─────────────────────────────────────┐
│ レセコンPC                          │
│ ┌───────────────────────────────┐ │
│ │ RDAS Agent (軽量版)            │ │
│ │ - レセコンフォルダ監視            │ │
│ │ - ネットワークストレージ自動アップロード       │ │
│ │ - リネーム・分類               │ │
│ │ - Box自動アップロード（3種類）│ │
│ └───────────────────────────────┘ │
└─────────────────────────────────────┘
         ↓ SMB
┌─────────────────────────────────────┐
│ ネットワークストレージサーバー                      │
│ - 正規フォルダに直接保存           │
│ - __INCOMING__フォルダ不要          │
└─────────────────────────────────────┘
```

**メリット**: 完全自動化（80%削減効果）
**デメリット**: レセコンPCのセキュリティリスク、本部承認必要

---

### 配置パターンB: 事務用PC配置
```
┌─────────────────────────────────────┐
│ レセコンPC                          │
│ - ダウンロード（手動）             │
│ - レセコン受信（手動）                │
│ - ネットワークストレージ __INCOMING__に手動アップロード│
└─────────────────────────────────────┘
         ↓ SMB（手動）
┌─────────────────────────────────────┐
│ ネットワークストレージサーバー                      │
│ __INCOMING__フォルダ                │
│ - 店舗がアップロードした生ファイル │
└─────────────────────────────────────┘
         ↓ RDAS監視（自動）
┌─────────────────────────────────────┐
│ 事務用PC                                │
│ ┌───────────────────────────────┐ │
│ │ RDAS Engine (フル機能版)      │ │
│ │ - __INCOMING__監視             │ │
│ │ - リネーム・分類               │ │
│ │ - 正規フォルダに移動           │ │
│ │ - Box自動アップロード（3種類）│ │
│ │ - ファイルコピー（フロー分岐）│ │
│ └───────────────────────────────┘ │
└─────────────────────────────────────┘
```

**メリット**: セキュア、一元管理、本部承認不要
**デメリット**: 手動アップロード必要（50%削減効果）

---

### 配置パターンC: ハイブリッド（推奨）
```
┌─────────────────────────────────────┐
│ レセコンPC                          │
│ ┌───────────────────────────────┐ │
│ │ RDAS Uploader (最小構成)       │ │
│ │ - レセコンフォルダ監視（軽量）    │ │
│ │ - ネットワークストレージ自動コピーのみ         │ │
│ │ - リネーム・分類なし           │ │
│ └───────────────────────────────┘ │
└─────────────────────────────────────┘
         ↓ SMB（自動コピー）
┌─────────────────────────────────────┐
│ ネットワークストレージサーバー                      │
│ __INCOMING__フォルダ                │
│ - RDASが自動コピーした生ファイル   │
└─────────────────────────────────────┘
         ↓ RDAS監視（自動）
┌─────────────────────────────────────┐
│ 事務用PC                                │
│ ┌───────────────────────────────┐ │
│ │ RDAS Engine (フル機能版)      │ │
│ │ - __INCOMING__監視             │ │
│ │ - リネーム・分類               │ │
│ │ - 正規フォルダに移動           │ │
│ │ - Box自動アップロード（3種類）│ │
│ │ - ファイルコピー（フロー分岐）│ │
│ └───────────────────────────────┘ │
└─────────────────────────────────────┘
```

**メリット**: セキュリティとメンテナンス性のバランス、70%削減効果
**デメリット**: 二段階の処理が必要

---

\newpage

# 2. アーキテクチャ設計

## 2.1 システム構成要素

### コンポーネント一覧

| コンポーネント | 役割 | 配置場所 | 開発言語 |
|--------------|------|---------|---------|
| **RDAS Uploader** | レセコンフォルダ監視・ネットワークストレージ自動コピー | レセコンPC | Python/Batch |
| **RDAS Engine** | メイン処理エンジン | 事務用PC | Python |
| **File Detector** | 帳票種類自動判定 | 事務用PC | Python |
| **File Renamer** | ファイル名標準化 | 事務用PC | Python |
| **Folder Classifier** | フォルダ分類・移動 | 事務用PC | Python |
| **Box Uploader** | 電帳法Box自動アップロード | 事務用PC | Python + Box SDK |
| **Flow Router** | フロー分岐判定・ファイルコピー | 事務用PC | Python |
| **Config Manager** | 設定管理 | 事務用PC | JSON |
| **Logger** | ログ管理 | 事務用PC | Python logging |

---

## 2.2 処理フロー全体像

```
[レセコンPC] RDAS Uploader
     ↓
[ネットワークストレージ] __INCOMING__フォルダ
     ↓
[事務用PC] RDAS Engine
     ├─→ File Detector（帳票種類判定）
     ├─→ File Renamer（リネーム）
     ├─→ Folder Classifier（フォルダ分類）
     ├─→ Flow Router（フロー分岐判定）
     │    ├─→ フローA: ネットワークストレージ正規フォルダに移動
     │    ├─→ フローB: ネットワークストレージ + 事務用PC印刷用コピー
     │    ├─→ フローC: RDAS対象外（スキップ）
     │    ├─→ フローD: ネットワークストレージ + Box + 事務用PC印刷用コピー
     │    ├─→ フローE: ネットワークストレージ + 事務用PC 基幹システム用コピー
     │    └─→ フローF: RDAS対象外（スキップ）
     └─→ Box Uploader（電帳法3種類のみ）
```

---

## 2.3 データストア

### ネットワークストレージサーバー（SMB）
```
\\vol\20_事業部名\10_部門名\01_課名\000{店舗番号}_{店舗名}\
  ├─ __INCOMING__\                    （受信フォルダ）
  ├─ 2025年度上期\                   （半期フォルダ）
  │   ├─ 04月\                       （月度フォルダ）
  │   │   ├─ 送信データ集計表\       （帳票種別フォルダ）
  │   │   ├─ オンライン受領書\
  │   │   ├─ 増減点連絡書\
  │   │   └─ ...
  │   ├─ 05月\
  │   └─ ...
  ├─ 2025年度下期\
  │   ├─ 10月\
  │   ├─ 11月\
  │   └─ ...
  └─ receipt\                        （レセプト専用フォルダ）
```

### 事務用PC ローカルストレージ
```
C:\RDAS\
  ├─ config\
  │   ├─ config.json                 （設定ファイル）
  │   ├─ csv_y_converted.csv         （帳票ID定義マスタ）
  │   └─ how_to_manage.csv           （フロー定義マスタ）
  ├─ logs\                           （ログフォルダ）
  │   ├─ rdas_YYYYMMDD.log
  │   └─ error_YYYYMMDD.log
  ├─ temp\                           （一時フォルダ）
  │   ├─ core_system\                   （基幹システム取込用）
  │   ├─ print\                      （印刷用）
  │   └─ box\                        （Box用）
  └─ src\                            （プログラム本体）
      ├─ main.py
      ├─ file_detector.py
      ├─ file_renamer.py
      ├─ folder_classifier.py
      ├─ flow_router.py
      ├─ box_uploader.py
      └─ ...
```

### Box クラウドストレージ
```
/電帳法対象帳票/
  ├─ 2025年度下期/
  │   ├─ 11月/
  │   │   ├─ 当座口振込通知書/
  │   │   │   └─ 20251130_当座口振込通知書_00001_サンプル店.pdf
  │   │   └─ ...
  │   └─ ...
  ├─ 2026年2月/
  │   ├─ 電子証明書領収書/
  │   └─ 報酬等支払調書/
  └─ ...
```

---

\newpage

# 3. 配置パターン比較

## 3.1 機能比較表

| 機能 | パターンA<br>(レセコンPC) | パターンB<br>(事務用PC) | パターンC<br>(ハイブリッド) |
|------|-------------------------|-------------------|--------------------------|
| **レセコンフォルダ監視** | ✅ 自動 | ❌ 手動 | ✅ 自動 |
| **ネットワークストレージ自動アップロード** | ✅ 自動 | ❌ 手動 | ✅ 自動 |
| **リネーム・分類** | ✅ 自動 | ✅ 自動 | ✅ 自動 |
| **Box自動アップロード** | ✅ 自動 | ✅ 自動 | ✅ 自動 |
| **フロー分岐判定** | ✅ 自動 | ✅ 自動 | ✅ 自動 |
| **ファイルコピー** | ✅ 自動 | ✅ 自動 | ✅ 自動 |
| **セキュリティ** | ⚠️ レセコンリスク | ✅ 高 | ✅ 高 |
| **メンテナンス性** | ❌ 店舗ごと | ✅ 一元管理 | ✅ 一元管理 |
| **本部承認** | ⚠️ 必要 | ✅ 不要 | ⚠️ 軽微（コピーのみ） |

---

## 3.2 削減効果比較

| 項目 | 手作業 | パターンA | パターンB | パターンC |
|------|-------|----------|----------|----------|
| **O工程** | 6h/年 | 6h/年 | 6h/年 | 6h/年 |
| **R工程** | 6h/年 | 6h/年 | 6h/年 | 6h/年 |
| **ネットワークストレージ手動アップロード** | - | **0h/年** | 4h/年 | **0h/年** |
| **Z工程（リネーム・分類）** | 25h/年 | **0h/年** | **0h/年** | **0h/年** |
| **ファイルコピー** | 4h/年 | **0h/年** | **0h/年** | **0h/年** |
| **S→PHA工程** | 1h/年 | 1h/年 | 1h/年 | 1h/年 |
| **B工程（Box）** | 3h/年 | **0h/年** | **0h/年** | **0h/年** |
| **P→RC工程** | 5h/年 | 5h/年 | 5h/年 | 5h/年 |
| **合計** | **50h/年** | **18h/年** | **22h/年** | **18h/年** |
| **削減率** | - | **64%** | **56%** | **64%** |

---

## 3.3 コスト比較

| 項目 | パターンA | パターンB | パターンC |
|------|----------|----------|----------|
| **開発工数** | 120h | 80h | 100h |
| **開発コスト** | ¥600,000 | ¥400,000 | ¥500,000 |
| **導入工数/店舗** | 2h | 0.5h | 1h |
| **導入コスト（500店舗）** | ¥5,000,000 | ¥1,250,000 | ¥2,500,000 |
| **年間運用コスト** | ¥200,000 | ¥50,000 | ¥100,000 |
| **初期投資合計** | ¥5,600,000 | ¥1,650,000 | ¥3,000,000 |
| **年間削減効果** | ¥24,000,000 | ¥21,000,000 | ¥24,000,000 |
| **ROI（1年目）** | 329% | 1,173% | 700% |
| **投資回収期間** | 85日 | 29日 | 46日 |

**結論**: パターンB（事務用PC配置）が**最もROIが高い**（約29日で回収）

---

## 3.4 推奨配置パターン

### フェーズ1: 事務用PC配置（パターンB）
```
【期間】導入初年度
【理由】
✅ 本部承認不要で即時導入可能
✅ 最もROIが高い（29日で投資回収）
✅ セキュリティリスクが最小
✅ メンテナンスが容易

【課題】
❌ 店舗スタッフがネットワークストレージに手動アップロード必要（4時間/年）
```

### フェーズ2: ハイブリッド配置（パターンC）
```
【期間】2年目以降
【理由】
✅ パターンBの実績を元に本部承認を取得
✅ レセコンPCには最小限の機能（コピーのみ）
✅ セキュリティリスクを最小化
✅ 削減効果を64%に向上

【前提条件】
⚠️ 本部承認: 「レセコンフォルダ→ネットワークストレージ自動コピー」のみ
⚠️ パイロット店舗で3か月検証
```

---

\newpage

# 4. データフロー設計

## 4.1 フローA: O → R → Z（19種類）

### 対象帳票
pjry, hjry, hasp, uasp, uket, edbn, skkg(CSV/PDF), chng, zogn(CSV), henr(CSV), sakr(CSV/PDF), sast(CSV), tttr(CSV/PDF), shst(CSV), skks, rrbs, tgft(CSV), fggk

### データフロー
```
[レセコンPC] O工程
  ↓ ダウンロード（手動）
[レセコンPC] R工程
  ↓ レセコン受信（手動）
[レセコンPC] RDAS Uploader
  ↓ ネットワークストレージ自動コピー
[ネットワークストレージ] __INCOMING__\pjry_20251010_123456.csv
  ↓ RDAS Engine監視
[事務用PC] File Detector
  ↓ 判定: pjry = 送信データ集計表 = フローA
[事務用PC] File Renamer
  ↓ リネーム: 20251010_送信データ集計表_00001_サンプル店.csv
[事務用PC] Folder Classifier
  ↓ 分類: 2025年度下期\10月\送信データ集計表\
[ネットワークストレージ] 正規フォルダに移動
  ✅ 完了
```

### 処理時間
- **手作業**: 35-45分（O+R+Z手動整理）
- **RDAS**: **10-15分**（O+Rのみ、Z自動）
- **削減率**: 約70%

---

## 4.2 フローB: O → R → Z → P → RC（5種類）

### 対象帳票
zogn(PDF), henr(PDF), sast(PDF), shst(PDF)

### データフロー
```
[レセコンPC] O工程
  ↓ ダウンロード（手動）
[レセコンPC] R工程
  ↓ レセコン受信（手動）
[レセコンPC] RDAS Uploader
  ↓ ネットワークストレージ自動コピー
[ネットワークストレージ] __INCOMING__\zogn_20251115_123456.pdf
  ↓ RDAS Engine監視
[事務用PC] File Detector
  ↓ 判定: zogn(PDF) = 増減点連絡書 = フローB
[事務用PC] Flow Router
  ↓ フローB判定 → ネットワークストレージ + 事務用PC印刷用コピー
[事務用PC] File Renamer
  ↓ リネーム: 20251115_増減点連絡書_00001_サンプル店.pdf
[事務用PC] Folder Classifier
  ├─→ [ネットワークストレージ] 2025年度下期\11月\増減点連絡書\ （正規保管）
  └─→ [事務用PC] C:\RDAS\temp\print\ （印刷用コピー）

[事務用PC] 印刷用フォルダから印刷（手動）
[店舗] 紙台帳保管（手動）
  ✅ 完了
```

### 処理時間
- **手作業**: 50-60分（O+R+Z手動整理+コピー+印刷+保管）
- **RDAS**: **25-30分**（O+R+印刷+保管、Z+コピー自動）
- **削減率**: 約50%

---

## 4.3 フローC: O → R → S → PHA → P → RC（4種類）

### 対象帳票
RECEIPTY.HEN/.SAH（返戻ファイル）

### データフロー
```
[レセコンPC] O工程
  ↓ ダウンロード（手動）
[レセコンPC] R工程
  ↓ レセコン受信（手動）
[レセコンPC] RDAS Uploader
  ↓ 判定: RECEIPTY.HEN = フローC = RDAS対象外
  ↓ スキップ（ネットワークストレージにコピーしない）

⚠️ RDASは処理しない

[レセコンPC] 手動でUSBメモリにコピー
  ↓
[事務用PC] 基幹システム手動取り込み（手動）
[事務用PC] 印刷（手動）
[店舗] 紙台帳保管（手動）
  ✅ 完了
```

### 処理時間
- **手作業**: 35-40分（O+R+コピー+基幹システム+印刷+保管）
- **RDAS**: **35-40分**（RDAS対象外のため削減なし）
- **削減率**: 0%

**注意**: フローCはネットワークストレージを経由しないため、RDASの対象外です。

---

## 4.4 フローD: O → R → Z → G → [B + P → RC]（3種類）

### 対象帳票
dskr（電子証明書領収書）, tgft（当座口振込通知書）PDF, hsst（報酬等支払調書）

### データフロー
```
[レセコンPC] O工程
  ↓ ダウンロード（手動）
[レセコンPC] R工程
  ↓ レセコン受信（手動）
[レセコンPC] RDAS Uploader
  ↓ ネットワークストレージ自動コピー
[ネットワークストレージ] __INCOMING__\tgft_20251130_123456.pdf
  ↓ RDAS Engine監視
[事務用PC] File Detector
  ↓ 判定: tgft(PDF) = 当座口振込通知書 = フローD
[事務用PC] Flow Router
  ↓ フローD判定 → ネットワークストレージ + Box + 事務用PC印刷用コピー
[事務用PC] File Renamer
  ↓ リネーム: 20251130_当座口振込通知書_00001_サンプル店.pdf
[事務用PC] Folder Classifier
  ├─→ [ネットワークストレージ] 2025年度下期\11月\当座口振込通知書\ （正規保管）
  ├─→ [事務用PC] C:\RDAS\temp\box\ （Box用コピー）
  └─→ [事務用PC] C:\RDAS\temp\print\ （印刷用コピー）

[事務用PC] Box Uploader
  ↓ Box API経由で自動アップロード
  ↓ 保管期限: 7年（自動設定）
[Box] /電帳法対象帳票/2025年度下期/11月/当座口振込通知書/
      20251130_当座口振込通知書_00001_サンプル店.pdf
  ✅ Box完了

[事務用PC] 印刷用フォルダから印刷（手動）
[店舗] 紙台帳保管（手動）
  ✅ 印刷完了
```

### 処理時間
- **手作業**: 60-70分（O+R+Z手動整理+コピー×2+Box手動+印刷+保管）
- **RDAS**: **25-30分**（O+R+印刷+保管、Z+コピー+Box自動）
- **削減率**: 約55%

**重要**: 電帳法対象のため、Box（7年保管義務）+ 紙台帳保管の両方が必要です。

---

## 4.5 フローE: O → R → Z → S → PHA（2種類）

### 対象帳票
fixf（請求確定状況）, fmei（振込額明細）

### データフロー
```
[レセコンPC] O工程
  ↓ ダウンロード（手動）
[レセコンPC] R工程
  ↓ レセコン受信（手動）
[レセコンPC] RDAS Uploader
  ↓ ネットワークストレージ自動コピー
[ネットワークストレージ] __INCOMING__\fixf.csv
  ↓ RDAS Engine監視
[事務用PC] File Detector
  ↓ 判定: fixf = 請求確定状況 = フローE
[事務用PC] Flow Router
  ↓ フローE判定 → ネットワークストレージ + 事務用PC 基幹システム用コピー（元ファイル名保持）

⚠️ 重要: 基幹システム用は元のファイル名を保持

[事務用PC] Folder Classifier
  ├─→ [ネットワークストレージ] 2025年度下期\10月\請求確定状況\
  │    └─ 20251020_請求確定状況_00001_サンプル店.csv （リネーム版）
  └─→ [事務用PC] C:\RDAS\temp\core_system\
       └─ fixf.csv （元ファイル名保持）

[事務用PC] 基幹システム手動取り込み（手動）
  ✅ 完了
```

### 処理時間
- **手作業**: 35-40分（O+R+コピー+Z手動整理+基幹システム）
- **RDAS**: **15-20分**（O+R+基幹システム、Z+コピー自動）
- **削減率**: 約50%

**重要**:
1. **ネットワークストレージ用**: リネーム版（標準ファイル名）
2. **基幹システム用**: 元のファイル名（fixf.csv, fmei.csv）

---

## 4.6 フローF: O → R → P → RC（5種類）

### 対象帳票
印刷帳票5種類（レセプト訂正内容確認、送信データ集計表、オンライン受領書、受付事務点検ASP結果、受付処理結果リスト）

### データフロー
```
[レセコンPC] O工程
  ↓ 画面表示（手動）
[レセコンPC] R工程
  ↓ 画面確認（手動）
[レセコンPC] RDAS Uploader
  ↓ 判定: 拡張子なし = フローF = RDAS対象外
  ↓ スキップ（ファイルとして存在しない）

⚠️ RDASは処理しない

[レセコンPC] 画面から直接印刷（手動）
[店舗] 紙台帳保管（手動）
  ✅ 完了
```

### 処理時間
- **手作業**: 20分（O+R+印刷+保管）
- **RDAS**: **20分**（RDAS対象外のため削減なし）
- **削減率**: 0%

**注意**: ファイルとして存在しないため、RDASの対象外です。

---

\newpage

# 5. 機能設計

## 5.1 File Detector（帳票種類自動判定）

### 判定ロジック（3段階）

#### 優先度1: CSV IDによる判定
```python
def detect_by_csv_id(filename):
    """
    CSVマスタ（csv_y_converted.csv）のCSV IDで判定
    例: pjry_20251010_123456.csv → pjry
    """
    csv_id = extract_csv_id_from_filename(filename)
    if csv_id in CSV_ID_MASTER:
        return CSV_ID_MASTER[csv_id]
    return None
```

#### 優先度2: PDFプレフィックスによる判定
```python
def detect_by_pdf_prefix(filename):
    """
    PDFファイルの場合、プレフィックスで判定
    例: zogn_20251115.pdf → zogn
    """
    if filename.endswith('.pdf'):
        prefix = filename.split('_')[0]
        if prefix in PDF_PREFIX_MASTER:
            return PDF_PREFIX_MASTER[prefix]
    return None
```

#### 優先度3: キーワードによる判定
```python
def detect_by_keyword(filename):
    """
    キーワードマッチングによる判定
    例: "増減点" → zogn
    """
    for keyword, doc_id in KEYWORD_MASTER.items():
        if keyword in filename:
            return doc_id
    return None
```

### 判定不能時の処理
```python
def handle_unknown_file(filename):
    """
    判定不能ファイルの処理
    1. __INCOMING__\unknown\ に移動
    2. ログに記録
    3. 管理者にメール通知
    """
    move_to_unknown_folder(filename)
    log_error(f"Unknown file: {filename}")
    send_email_notification(filename)
```

---

## 5.2 File Renamer（ファイル名標準化）

### 標準ファイル名形式
```
YYYYMMDD_{帳票名}_{店舗番号5桁}_{店舗名}.{拡張子}

例:
20251115_増減点連絡書_00001_サンプル店.pdf
20251020_請求確定状況_00123_サンプル2号店.csv
```

### リネームロジック
```python
def rename_file(original_filename, doc_id, store_code, store_name):
    """
    ファイル名を標準形式にリネーム
    """
    # 1. 元ファイルから日付を抽出
    date = extract_date_from_filename(original_filename)
    if not date:
        date = datetime.now().strftime('%Y%m%d')

    # 2. 帳票名を取得
    doc_name = DOC_ID_TO_NAME[doc_id]

    # 3. 店舗番号を5桁にパディング
    store_code_5digit = store_code.zfill(5)

    # 4. 拡張子を取得
    ext = os.path.splitext(original_filename)[1]

    # 5. 標準ファイル名を生成
    new_filename = f"{date}_{doc_name}_{store_code_5digit}_{store_name}{ext}"

    return new_filename
```

### 重複ファイル名の処理
```python
def handle_duplicate_filename(new_filename):
    """
    重複ファイル名の処理
    例: 20251115_増減点連絡書_00001_サンプル店(2).pdf
    """
    if file_exists(new_filename):
        base, ext = os.path.splitext(new_filename)
        counter = 2
        while file_exists(f"{base}({counter}){ext}"):
            counter += 1
        new_filename = f"{base}({counter}){ext}"
    return new_filename
```

---

## 5.3 Folder Classifier（フォルダ分類・移動）

### フォルダ構造生成ロジック
```python
def classify_folder(doc_id, date):
    """
    フォルダ構造を生成
    例: 2025年度下期\11月\増減点連絡書\
    """
    # 1. 年度・半期を判定
    fiscal_year, half_year = get_fiscal_period(date)
    # 例: 2025, "下期"

    # 2. 月度を抽出
    month = date.strftime('%m月')
    # 例: "11月"

    # 3. 帳票名フォルダを取得
    doc_name = DOC_ID_TO_NAME[doc_id]
    # 例: "増減点連絡書"

    # 4. フォルダパスを生成
    folder_path = f"{fiscal_year}年度{half_year}\\{month}\\{doc_name}\\"
    # 例: 2025年度下期\11月\増減点連絡書\

    return folder_path
```

### 年度・半期判定ロジック
```python
def get_fiscal_period(date):
    """
    年度・半期を判定
    調剤業界の会計年度: 4月開始
    上期: 4-9月
    下期: 10-3月
    """
    month = date.month
    year = date.year

    if 4 <= month <= 9:
        # 上期
        fiscal_year = year
        half_year = "上期"
    else:
        # 下期（10-12月は同年度、1-3月は前年度）
        if 10 <= month <= 12:
            fiscal_year = year
        else:  # 1-3月
            fiscal_year = year - 1
        half_year = "下期"

    return fiscal_year, half_year
```

---

## 5.4 Flow Router（フロー分岐判定・ファイルコピー）

### フロー判定ロジック
```python
def determine_flow(doc_id, extension):
    """
    フロー判定
    """
    flow_map = {
        # フローA: ネットワークストレージのみ
        'pjry': 'A', 'hjry': 'A', 'hasp': 'A', 'uasp': 'A', 'uket': 'A',
        'edbn': 'A', 'chng': 'A', 'skks': 'A', 'rrbs': 'A', 'fggk': 'A',

        # フローB: ネットワークストレージ + 印刷（PDF版のみ）
        'zogn': 'B' if extension == '.pdf' else 'A',
        'henr': 'B' if extension == '.pdf' else 'A',
        'sast': 'B' if extension == '.pdf' else 'A',
        'shst': 'B' if extension == '.pdf' else 'A',

        # フローC: RDAS対象外（返戻ファイル）
        'RECEIPTY': 'C',

        # フローD: ネットワークストレージ + Box + 印刷
        'dskr': 'D', 'hsst': 'D',
        'tgft': 'D' if extension == '.pdf' else 'A',

        # フローE: ネットワークストレージ + 基幹システム
        'fixf': 'E', 'fmei': 'E',
    }

    return flow_map.get(doc_id, None)
```

### ファイルコピーロジック
```python
def route_file(original_file, doc_id, flow, renamed_file):
    """
    フロー別ファイルコピー
    """
    if flow == 'A':
        # フローA: ネットワークストレージ正規フォルダに移動のみ
        move_to_network(renamed_file)

    elif flow == 'B':
        # フローB: ネットワークストレージ + 事務用PC印刷用コピー
        move_to_network(renamed_file)
        copy_to_office_pc_print(renamed_file)

    elif flow == 'C':
        # フローC: RDAS対象外（スキップ）
        log_info(f"Flow C: Skipped {original_file}")

    elif flow == 'D':
        # フローD: ネットワークストレージ + Box + 事務用PC印刷用コピー
        move_to_network(renamed_file)
        copy_to_office_pc_box(renamed_file)
        copy_to_office_pc_print(renamed_file)

    elif flow == 'E':
        # フローE: ネットワークストレージ + 事務用PC 基幹システム用コピー（元ファイル名保持）
        move_to_network(renamed_file)
        copy_to_office_pc_core_system(original_file)  # ← 重要: 元ファイル名
```

---

## 5.5 Box Uploader（電帳法Box自動アップロード）

### Box SDK初期化
```python
from boxsdk import OAuth2, Client

def initialize_box_client():
    """
    Box SDK初期化
    """
    oauth = OAuth2(
        client_id=CONFIG['box_client_id'],
        client_secret=CONFIG['box_client_secret'],
        access_token=CONFIG['box_access_token'],
    )
    client = Client(oauth)
    return client
```

### アップロードロジック
```python
def upload_to_box(file_path, doc_id, date, store_code, store_name):
    """
    Box電帳法アップロード
    対象: dskr, tgft(PDF), hsst のみ
    """
    # 1. 対象ファイルか確認
    if doc_id not in ['dskr', 'tgft', 'hsst']:
        log_info(f"Not Box target: {doc_id}")
        return

    # 2. Box上のフォルダパスを生成
    fiscal_year, half_year = get_fiscal_period(date)
    month = date.strftime('%m月')
    doc_name = DOC_ID_TO_NAME[doc_id]

    if doc_id in ['dskr', 'hsst']:
        # 年次帳票は2月フォルダに保存
        box_folder_path = f"/電帳法対象帳票/{fiscal_year}年2月/{doc_name}"
    else:
        # 月次帳票
        box_folder_path = f"/電帳法対象帳票/{fiscal_year}年度{half_year}/{month}/{doc_name}"

    # 3. Boxフォルダを取得（存在しなければ作成）
    box_folder = get_or_create_box_folder(box_folder_path)

    # 4. ファイルをアップロード
    with open(file_path, 'rb') as f:
        uploaded_file = box_folder.upload_stream(f, os.path.basename(file_path))

    # 5. 7年保管設定を適用
    set_retention_policy(uploaded_file, years=7)

    log_info(f"Box upload success: {file_path} → {box_folder_path}")
```

### 保管期限設定
```python
def set_retention_policy(box_file, years=7):
    """
    Box保管期限設定（電帳法: 7年）
    """
    retention_end_date = datetime.now() + timedelta(days=365 * years)
    box_file.update_info({
        'disposition_at': retention_end_date.isoformat()
    })
```

---

\newpage

# 6. セキュリティ設計

## 6.1 認証・認可

### ネットワークストレージ認証
```python
def connect_to_network(store_code):
    """
    ネットワークストレージサーバー認証
    """
    server = r"\\vol\20_事業部名\10_部門名\01_課名"
    username = f"EXAMPLE-DOMAIN\\0{store_code}-user"
    password = get_password_from_secure_store(store_code)

    # SMB認証
    smb_connection = SMBConnection(username, password, "", server)
    return smb_connection
```

### Box認証
```python
def authenticate_box():
    """
    Box OAuth2認証
    """
    oauth = OAuth2(
        client_id=CONFIG['box_client_id'],
        client_secret=CONFIG['box_client_secret'],
        access_token=CONFIG['box_access_token'],
        refresh_token=CONFIG['box_refresh_token'],
    )

    # トークンリフレッシュ
    access_token, refresh_token = oauth.refresh(None)
    save_tokens_to_secure_store(access_token, refresh_token)

    return Client(oauth)
```

---

## 6.2 データ保護

### 設定ファイルの暗号化
```python
import cryptography.fernet

def encrypt_config(config_data):
    """
    設定ファイル暗号化
    """
    key = Fernet.generate_key()
    cipher = Fernet(key)
    encrypted_data = cipher.encrypt(config_data.encode())
    return encrypted_data

def decrypt_config(encrypted_data):
    """
    設定ファイル復号化
    """
    key = get_encryption_key_from_secure_store()
    cipher = Fernet(key)
    decrypted_data = cipher.decrypt(encrypted_data).decode()
    return decrypted_data
```

### ログの個人情報マスキング
```python
def mask_sensitive_info(log_message):
    """
    ログの個人情報マスキング
    """
    # 店舗名をマスキング
    log_message = re.sub(r'_(.*?)\.', '_*****.', log_message)

    # パスワードをマスキング
    log_message = re.sub(r'password=\S+', 'password=*****', log_message)

    return log_message
```

---

## 6.3 監査ログ

### ログ記録
```python
import logging

def setup_logging():
    """
    ログ設定
    """
    logging.basicConfig(
        level=logging.INFO,
        format='%(asctime)s [%(levelname)s] %(message)s',
        handlers=[
            logging.FileHandler(f'C:\\RDAS\\logs\\rdas_{datetime.now():%Y%m%d}.log'),
            logging.StreamHandler()
        ]
    )

def log_file_operation(operation, filename, result):
    """
    ファイル操作ログ
    """
    logging.info(f"{operation}: {filename} - {result}")

    # 監査ログに記録
    audit_log = {
        'timestamp': datetime.now().isoformat(),
        'operation': operation,
        'filename': mask_sensitive_info(filename),
        'result': result,
        'user': os.getlogin(),
        'hostname': socket.gethostname(),
    }
    save_audit_log(audit_log)
```

---

\newpage

# 7. 運用設計

## 7.1 起動・停止

### Windows サービス化
```batch
@echo off
REM RDAS Engine をWindowsサービスとして登録
sc create RDASEngine binPath= "C:\RDAS\src\main.py" start= auto
sc description RDASEngine "Receipt Document Archive System Engine"
sc start RDASEngine
```

### 起動スクリプト
```python
# main.py
if __name__ == '__main__':
    log_info("RDAS Engine starting...")

    # 1. 設定ファイル読み込み
    config = load_config('C:\\RDAS\\config\\config.json')

    # 2. ネットワークストレージフォルダ監視開始
    watch_folder(config['incoming_folder'])

    # 3. 定期実行タスク開始
    schedule.every(5).minutes.do(process_incoming_files)

    # 4. メインループ
    while True:
        schedule.run_pending()
        time.sleep(60)
```

---

## 7.2 監視・通知

### エラー通知メール
```python
import smtplib
from email.mime.text import MIMEText

def send_error_notification(error_message, filename):
    """
    エラー通知メール送信
    """
    msg = MIMEText(f"""
    RDASでエラーが発生しました。

    ファイル: {filename}
    エラー: {error_message}

    確認してください。
    """)

    msg['Subject'] = '[RDAS] エラー通知'
    msg['From'] = 'rdas@example.com'
    msg['To'] = 'admin@example.com'

    smtp = smtplib.SMTP('smtp.example.com', 587)
    smtp.sendmail(msg['From'], [msg['To']], msg.as_string())
    smtp.quit()
```

### 処理完了通知
```python
def send_completion_notification(processed_count, error_count):
    """
    処理完了通知
    """
    msg = MIMEText(f"""
    RDAS処理が完了しました。

    処理成功: {processed_count}件
    処理失敗: {error_count}件

    詳細はログを確認してください。
    """)

    msg['Subject'] = '[RDAS] 処理完了通知'
    msg['From'] = 'rdas@example.com'
    msg['To'] = 'admin@example.com'

    smtp = smtplib.SMTP('smtp.example.com', 587)
    smtp.sendmail(msg['From'], [msg['To']], msg.as_string())
    smtp.quit()
```

---

## 7.3 バックアップ・リカバリ

### 処理前バックアップ
```python
def backup_file_before_processing(original_file):
    """
    処理前にファイルをバックアップ
    """
    backup_folder = 'C:\\RDAS\\backup'
    backup_file = os.path.join(backup_folder, f"{datetime.now():%Y%m%d%H%M%S}_{os.path.basename(original_file)}")
    shutil.copy2(original_file, backup_file)
    log_info(f"Backup: {original_file} → {backup_file}")
```

### リカバリ手順
```python
def recover_from_error(failed_file):
    """
    エラー時のリカバリ
    """
    # 1. バックアップから復元
    backup_file = find_latest_backup(failed_file)
    if backup_file:
        shutil.copy2(backup_file, failed_file)
        log_info(f"Recovered: {failed_file} from {backup_file}")

    # 2. __INCOMING__に戻す
    incoming_folder = 'Z:\\__INCOMING__'
    shutil.move(failed_file, incoming_folder)
    log_info(f"Moved back to INCOMING: {failed_file}")

    # 3. 再処理キューに追加
    add_to_retry_queue(failed_file)
```

---

\newpage

# 8. 拡張性設計

## 8.1 新規帳票種類への対応

### CSVマスタ追加
```csv
# csv_y_converted.csv に新規帳票IDを追加
csv_id,doc_name_jp,doc_name_en,category,flow,rc_code,box_required
newid,新規帳票,New Document,payment,A,,0
```

### 設定ファイル更新
```json
{
  "document_types": {
    "newid": {
      "name": "新規帳票",
      "flow": "A",
      "folder": "新規帳票",
      "box_required": false
    }
  }
}
```

**重要**: コード修正不要。CSVマスタと設定ファイルの更新のみで対応可能。

---

## 8.2 新規フローパターンへの対応

### フローG: 新規パターン追加例
```python
# flow_router.py に追加
def route_file(original_file, doc_id, flow, renamed_file):
    if flow == 'G':
        # 新規フローG: ネットワークストレージ + 新規システム連携
        move_to_network(renamed_file)
        copy_to_new_system(renamed_file)
```

---

## 8.3 国保対応への拡張

### 国保帳票の追加
```python
# 現状: 社保29種類のみ対応
# 将来: 国保8カテゴリ追加

KOKUHO_CATEGORIES = {
    '[国保-1]': '返戻関連',
    '[国保-2]': '増減点関連',
    '[国保-3]': '資格確認関連',
    '[国保-4]': '過誤関連',
    '[国保-5]': '審査結果関連',
    '[国保-6]': '突合点検関連',
    '[国保-7]': '支払額・決定通知関連',
    '[国保-8]': 'その他',
}
```

---

## 8.4 スケジューリング機能への拡張

### 将来実装予定（Phase 2）
```python
def check_missing_documents_by_wave(wave, grace_period):
    """
    波別の不足帳票チェック
    """
    expected_docs = get_expected_docs_for_wave(wave)
    actual_docs = get_actual_docs_from_network()

    missing_docs = set(expected_docs) - set(actual_docs)

    if missing_docs and datetime.now() > grace_period:
        send_alert(f"Missing documents: {missing_docs}")
```

---

**文書管理番号:** RDAS-CONCEPT-2025-001
**最終更新日:** 2025-11-28
**承認者:** （未定）

---

*本文書は、RDAS（Receipt Document Archive System）のコンセプトデザインを記載した公式文書です。*
