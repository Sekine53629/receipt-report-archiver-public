#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
PDF Table to CSV Converter
============================
PDFファイルから表形式データを抽出してCSVに変換するスクリプト

使用ライブラリ:
- pdfplumber: PDFテーブル抽出
- pandas: データ整形・CSV出力
- openpyxl: Excel形式の出力サポート（オプション）

使用例:
    python pdf_to_csv_converter.py input.pdf output.csv
    python pdf_to_csv_converter.py --dir ./pdfs --output ./csvs
"""

import pdfplumber
import pandas as pd
import argparse
import logging
from pathlib import Path
from typing import List, Optional
import sys


# ロギング設定
logging.basicConfig(
    level=logging.INFO,
    format='[%(levelname)s] %(message)s',
    handlers=[
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)


def extract_tables_from_pdf(pdf_path: Path,
                            start_page: int = 0,
                            end_page: Optional[int] = None,
                            table_settings: Optional[dict] = None) -> List[pd.DataFrame]:
    """
    PDFファイルから全ページの表を抽出

    Args:
        pdf_path: PDFファイルパス
        start_page: 開始ページ番号（0始まり）
        end_page: 終了ページ番号（Noneの場合は最後まで）
        table_settings: pdfplumberのテーブル抽出設定

    Returns:
        抽出したDataFrameのリスト
    """
    if table_settings is None:
        # デフォルト設定（日本語PDFに最適化）
        table_settings = {
            "vertical_strategy": "lines",
            "horizontal_strategy": "lines",
            "snap_tolerance": 3,
            "join_tolerance": 3,
            "edge_min_length": 3,
            "min_words_vertical": 3,
            "min_words_horizontal": 1,
        }

    dataframes = []

    try:
        with pdfplumber.open(pdf_path) as pdf:
            total_pages = len(pdf.pages)
            logger.info(f"PDFを開きました: {pdf_path.name} (総ページ数: {total_pages})")

            # ページ範囲の決定
            if end_page is None or end_page > total_pages:
                end_page = total_pages

            # 各ページを処理
            for page_num in range(start_page, end_page):
                page = pdf.pages[page_num]
                logger.info(f"ページ {page_num + 1}/{total_pages} を処理中...")

                # テーブル抽出
                table = page.extract_table(table_settings)

                if table is None or len(table) == 0:
                    logger.warning(f"ページ {page_num + 1}: テーブルが見つかりませんでした")
                    continue

                # DataFrameに変換
                if len(table) > 1:
                    # 1行目をヘッダーとして使用
                    headers = table[0]
                    # ヘッダーの重複を解消
                    seen = {}
                    unique_headers = []
                    for h in headers:
                        if h is None or h == '':
                            h = 'Column'
                        if h in seen:
                            seen[h] += 1
                            unique_headers.append(f"{h}_{seen[h]}")
                        else:
                            seen[h] = 0
                            unique_headers.append(h)

                    df = pd.DataFrame(table[1:], columns=unique_headers)
                else:
                    # ヘッダーなしの場合
                    df = pd.DataFrame(table)

                # ページ番号を追加
                df.insert(0, 'ページ番号', f"{page_num + 1}p")

                # 改行文字を削除
                df = df.replace(r'[\r\n]+', ' ', regex=True)

                # 空白セルを整理
                df = df.replace(r'^\s*$', '', regex=True)

                logger.info(f"ページ {page_num + 1}: {len(df)}行のデータを抽出")
                dataframes.append(df)

    except Exception as e:
        logger.error(f"PDF処理中にエラーが発生しました: {e}")
        raise

    return dataframes


def merge_dataframes(dataframes: List[pd.DataFrame],
                     deduplicate_headers: bool = True) -> pd.DataFrame:
    """
    複数のDataFrameを結合

    Args:
        dataframes: 結合するDataFrameのリスト
        deduplicate_headers: ヘッダー行の重複を削除するか

    Returns:
        結合されたDataFrame
    """
    if not dataframes:
        logger.warning("結合するデータがありません")
        return pd.DataFrame()

    # 全DataFrameを縦方向に結合
    merged_df = pd.concat(dataframes, ignore_index=True)

    if deduplicate_headers:
        # ヘッダーと同じ内容の行を削除（複数ページにまたがる表の場合）
        header_row = merged_df.columns.tolist()
        merged_df = merged_df[~merged_df.apply(lambda row: row.tolist() == header_row, axis=1)]

    # 完全に空の行を削除
    merged_df = merged_df.dropna(how='all')

    logger.info(f"データを結合しました: 総行数 {len(merged_df)} 行")
    return merged_df


def save_to_csv(df: pd.DataFrame, output_path: Path, encoding: str = 'utf-8-sig'):
    """
    DataFrameをCSVファイルとして保存

    Args:
        df: 保存するDataFrame
        output_path: 出力ファイルパス
        encoding: 文字エンコーディング（デフォルト: utf-8-sig）
    """
    try:
        # 出力ディレクトリが存在しない場合は作成
        output_path.parent.mkdir(parents=True, exist_ok=True)

        # CSV保存
        df.to_csv(output_path, index=False, encoding=encoding)
        logger.info(f"CSVファイルを保存しました: {output_path}")
        logger.info(f"  - 行数: {len(df)}")
        logger.info(f"  - 列数: {len(df.columns)}")

    except Exception as e:
        logger.error(f"CSV保存中にエラーが発生しました: {e}")
        raise


def save_to_excel(df: pd.DataFrame, output_path: Path):
    """
    DataFrameをExcelファイルとして保存（openpyxl使用）

    Args:
        df: 保存するDataFrame
        output_path: 出力ファイルパス
    """
    try:
        # 出力ディレクトリが存在しない場合は作成
        output_path.parent.mkdir(parents=True, exist_ok=True)

        # Excel保存
        df.to_excel(output_path, index=False, engine='openpyxl')
        logger.info(f"Excelファイルを保存しました: {output_path}")

    except Exception as e:
        logger.error(f"Excel保存中にエラーが発生しました: {e}")
        raise


def process_single_pdf(pdf_path: Path,
                      output_path: Path,
                      output_format: str = 'csv',
                      start_page: int = 0,
                      end_page: Optional[int] = None) -> bool:
    """
    単一PDFファイルを処理

    Args:
        pdf_path: 入力PDFファイルパス
        output_path: 出力ファイルパス
        output_format: 出力形式（'csv' or 'excel'）
        start_page: 開始ページ（0始まり）
        end_page: 終了ページ（Noneの場合は最後まで）

    Returns:
        成功したかどうか
    """
    try:
        logger.info(f"=== PDF変換開始: {pdf_path.name} ===")

        # テーブル抽出
        dataframes = extract_tables_from_pdf(pdf_path, start_page, end_page)

        if not dataframes:
            logger.warning(f"テーブルが見つかりませんでした: {pdf_path.name}")
            return False

        # データ結合
        merged_df = merge_dataframes(dataframes)

        # 保存
        if output_format == 'excel':
            if not output_path.suffix == '.xlsx':
                output_path = output_path.with_suffix('.xlsx')
            save_to_excel(merged_df, output_path)
        else:
            if not output_path.suffix == '.csv':
                output_path = output_path.with_suffix('.csv')
            save_to_csv(merged_df, output_path)

        logger.info(f"=== 変換完了: {output_path.name} ===\n")
        return True

    except Exception as e:
        logger.error(f"処理中にエラーが発生しました: {e}")
        return False


def process_directory(input_dir: Path,
                     output_dir: Path,
                     output_format: str = 'csv',
                     pattern: str = '*.pdf') -> int:
    """
    ディレクトリ内の全PDFファイルを処理

    Args:
        input_dir: 入力ディレクトリ
        output_dir: 出力ディレクトリ
        output_format: 出力形式（'csv' or 'excel'）
        pattern: PDFファイルの検索パターン

    Returns:
        成功した変換数
    """
    pdf_files = sorted(input_dir.glob(pattern))

    if not pdf_files:
        logger.warning(f"PDFファイルが見つかりません: {input_dir}")
        return 0

    logger.info(f"{len(pdf_files)}個のPDFファイルを検出しました")

    success_count = 0
    for pdf_path in pdf_files:
        # 出力ファイル名を決定
        if output_format == 'excel':
            output_path = output_dir / f"{pdf_path.stem}.xlsx"
        else:
            output_path = output_dir / f"{pdf_path.stem}.csv"

        # 処理実行
        if process_single_pdf(pdf_path, output_path, output_format):
            success_count += 1

    logger.info(f"\n=== 一括変換完了 ===")
    logger.info(f"成功: {success_count}/{len(pdf_files)} ファイル")
    return success_count


def main():
    """メイン処理"""
    parser = argparse.ArgumentParser(
        description='PDFファイルからテーブルデータを抽出してCSV/Excelに変換',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
使用例:
  # 単一ファイル変換（CSV）
  python pdf_to_csv_converter.py input.pdf output.csv

  # 単一ファイル変換（Excel）
  python pdf_to_csv_converter.py input.pdf output.xlsx --format excel

  # ディレクトリ一括変換
  python pdf_to_csv_converter.py --dir ./pdfs --output ./csvs

  # ページ範囲指定
  python pdf_to_csv_converter.py input.pdf output.csv --start 0 --end 5
        """
    )

    # 引数定義
    parser.add_argument('input', nargs='?', type=str,
                       help='入力PDFファイルパス（--dirを使用しない場合は必須）')
    parser.add_argument('output', nargs='?', type=str,
                       help='出力ファイルパス（--dirを使用しない場合は必須）')
    parser.add_argument('--dir', type=str, dest='input_dir',
                       help='入力PDFディレクトリ（一括変換モード）')
    parser.add_argument('--output-dir', type=str, dest='output_dir',
                       help='出力ディレクトリ（一括変換モード）')
    parser.add_argument('--format', choices=['csv', 'excel'], default='csv',
                       help='出力形式（デフォルト: csv）')
    parser.add_argument('--start', type=int, default=0,
                       help='開始ページ番号（0始まり、デフォルト: 0）')
    parser.add_argument('--end', type=int, default=None,
                       help='終了ページ番号（指定しない場合は最後まで）')
    parser.add_argument('--pattern', type=str, default='*.pdf',
                       help='PDFファイル検索パターン（デフォルト: *.pdf）')
    parser.add_argument('--verbose', action='store_true',
                       help='詳細ログを表示')

    args = parser.parse_args()

    # ログレベル設定
    if args.verbose:
        logger.setLevel(logging.DEBUG)

    # モード判定
    if args.input_dir:
        # ディレクトリ一括変換モード
        input_dir = Path(args.input_dir)
        output_dir = Path(args.output_dir) if args.output_dir else input_dir / 'output'

        if not input_dir.exists():
            logger.error(f"入力ディレクトリが存在しません: {input_dir}")
            sys.exit(1)

        success_count = process_directory(input_dir, output_dir, args.format, args.pattern)
        sys.exit(0 if success_count > 0 else 1)

    else:
        # 単一ファイル変換モード
        if not args.input or not args.output:
            parser.print_help()
            logger.error("\n[エラー] 入力ファイルと出力ファイルを指定してください")
            sys.exit(1)

        pdf_path = Path(args.input)
        output_path = Path(args.output)

        if not pdf_path.exists():
            logger.error(f"入力ファイルが存在しません: {pdf_path}")
            sys.exit(1)

        success = process_single_pdf(pdf_path, output_path, args.format,
                                     args.start, args.end)
        sys.exit(0 if success else 1)


if __name__ == '__main__':
    main()
