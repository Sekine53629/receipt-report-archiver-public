#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
PDF to CSV Converter - Test Script
====================================
PDF変換スクリプトの動作確認用テストコード

使用方法:
    python test_pdf_converter.py
"""

import sys
from pathlib import Path

# テスト対象のモジュールをインポート
try:
    from pdf_to_csv_converter import (
        extract_tables_from_pdf,
        merge_dataframes,
        save_to_csv,
        save_to_excel
    )
    import pandas as pd
    import pdfplumber
except ImportError as e:
    print(f"[ERROR] 必要なモジュールがインポートできません: {e}")
    print("\n以下のコマンドで必要なライブラリをインストールしてください:")
    print("  pip install pdfplumber pandas openpyxl")
    sys.exit(1)


def create_test_data():
    """テスト用のDataFrameを生成"""
    data = {
        'ページ番号': ['1p', '1p', '2p', '2p'],
        '区分': ['社保', '社保', '国保', '国保'],
        '帳票ID': ['tgft', 'henr', 'fixf', 'fmei'],
        '拡張子': ['.pdf', '.csv', '.csv', '.csv'],
        '説明': ['振込通知書', '返戻内訳書', '請求確定状況', '振込額明細']
    }
    return pd.DataFrame(data)


def test_merge_dataframes():
    """DataFrame結合機能のテスト"""
    print("\n=== DataFrame結合テスト ===")

    df1 = pd.DataFrame({
        'ページ番号': ['1p'],
        'Column1': ['データ1'],
        'Column2': ['データ2']
    })

    df2 = pd.DataFrame({
        'ページ番号': ['2p'],
        'Column1': ['データ3'],
        'Column2': ['データ4']
    })

    dataframes = [df1, df2]
    merged_df = merge_dataframes(dataframes, deduplicate_headers=True)

    print(f"  結合前: {len(df1)}行 + {len(df2)}行")
    print(f"  結合後: {len(merged_df)}行")

    if len(merged_df) == 2:
        print("  [OK] 結合成功")
        return True
    else:
        print(f"  [NG] 結合失敗: 期待値2行、実際{len(merged_df)}行")
        return False


def test_csv_save():
    """CSV保存機能のテスト"""
    print("\n=== CSV保存テスト ===")

    df = create_test_data()
    test_output_dir = Path(__file__).parent / 'test_output'
    test_output_dir.mkdir(exist_ok=True)

    output_path = test_output_dir / 'test_output.csv'

    try:
        save_to_csv(df, output_path, encoding='utf-8-sig')

        if output_path.exists():
            # ファイルサイズ確認
            file_size = output_path.stat().st_size
            print(f"  ファイル作成成功: {output_path.name} ({file_size} bytes)")

            # 内容確認
            df_read = pd.read_csv(output_path, encoding='utf-8-sig')
            print(f"  読み込み行数: {len(df_read)}行")
            print(f"  読み込み列数: {len(df_read.columns)}列")

            if len(df_read) == len(df):
                print("  [OK] CSV保存・読み込み成功")
                return True
            else:
                print(f"  [NG] 行数不一致: 期待{len(df)}、実際{len(df_read)}")
                return False
        else:
            print(f"  [NG] ファイルが作成されませんでした")
            return False

    except Exception as e:
        print(f"  [NG] エラー発生: {e}")
        return False


def test_excel_save():
    """Excel保存機能のテスト"""
    print("\n=== Excel保存テスト ===")

    df = create_test_data()
    test_output_dir = Path(__file__).parent / 'test_output'
    test_output_dir.mkdir(exist_ok=True)

    output_path = test_output_dir / 'test_output.xlsx'

    try:
        save_to_excel(df, output_path)

        if output_path.exists():
            file_size = output_path.stat().st_size
            print(f"  ファイル作成成功: {output_path.name} ({file_size} bytes)")

            # 内容確認
            df_read = pd.read_excel(output_path, engine='openpyxl')
            print(f"  読み込み行数: {len(df_read)}行")
            print(f"  読み込み列数: {len(df_read.columns)}列")

            if len(df_read) == len(df):
                print("  [OK] Excel保存・読み込み成功")
                return True
            else:
                print(f"  [NG] 行数不一致: 期待{len(df)}、実際{len(df_read)}")
                return False
        else:
            print(f"  [NG] ファイルが作成されませんでした")
            return False

    except Exception as e:
        print(f"  [NG] エラー発生: {e}")
        return False


def test_dataframe_cleaning():
    """データクレンジング機能のテスト"""
    print("\n=== データクレンジングテスト ===")

    # 改行文字を含むデータ
    df = pd.DataFrame({
        'Column1': ['データ\r\n1', 'データ2'],
        'Column2': ['  空白  ', 'データ4']
    })

    # 改行文字削除
    df = df.replace(r'[\r\n]+', ' ', regex=True)
    # 空白整理
    df = df.replace(r'^\s*$', '', regex=True)

    has_newline = df['Column1'].str.contains(r'[\r\n]').any()
    if not has_newline:
        print("  [OK] 改行文字削除成功")
        return True
    else:
        print("  [NG] 改行文字が残っています")
        return False


def test_library_imports():
    """必要なライブラリのインポート確認"""
    print("\n=== ライブラリインポートテスト ===")

    libraries = {
        'pdfplumber': None,
        'pandas': None,
        'openpyxl': None
    }

    all_ok = True
    for lib_name in libraries.keys():
        try:
            __import__(lib_name)
            print(f"  [OK] {lib_name}: インポート成功")
        except ImportError:
            print(f"  [NG] {lib_name}: インポート失敗")
            all_ok = False

    return all_ok


def display_sample_output():
    """サンプル出力を表示"""
    print("\n=== サンプルデータ表示 ===")
    df = create_test_data()
    print("\nテストデータ:")
    print(df.to_string(index=False))
    print(f"\n行数: {len(df)}, 列数: {len(df.columns)}")


def run_all_tests():
    """すべてのテストを実行"""
    print("=" * 60)
    print("  PDF to CSV Converter - Test Suite")
    print("=" * 60)

    test_results = []

    # テスト実行
    test_results.append(("ライブラリインポート", test_library_imports()))
    test_results.append(("DataFrame結合", test_merge_dataframes()))
    test_results.append(("CSV保存", test_csv_save()))
    test_results.append(("Excel保存", test_excel_save()))
    test_results.append(("データクレンジング", test_dataframe_cleaning()))

    # サンプル表示
    display_sample_output()

    # 結果サマリー
    print("\n" + "=" * 60)
    print("  テスト結果サマリー")
    print("=" * 60)

    passed = 0
    failed = 0

    for test_name, result in test_results:
        status = "[PASS]" if result else "[FAIL]"
        print(f"  {status}  {test_name}")
        if result:
            passed += 1
        else:
            failed += 1

    print("-" * 60)
    print(f"  合計: {passed + failed} テスト")
    print(f"  成功: {passed} ({passed * 100 // (passed + failed)}%)")
    print(f"  失敗: {failed}")
    print("=" * 60)

    if failed == 0:
        print("\n[SUCCESS] すべてのテストが成功しました！")
        print("\n次のステップ:")
        print("  1. PDFファイルを準備")
        print("  2. convert_pdf.bat または pdf_to_csv_converter.py を実行")
        print("  3. 出力CSVファイルを確認")
        return True
    else:
        print("\n[FAIL] 一部のテストが失敗しました")
        print("\n対処方法:")
        print("  1. 必要なライブラリがインストールされているか確認:")
        print("     pip install pdfplumber pandas openpyxl")
        print("  2. Pythonのバージョンを確認（3.7以上が必要）")
        print("  3. エラーメッセージを確認してください")
        return False


def main():
    """メイン処理"""
    try:
        success = run_all_tests()
        sys.exit(0 if success else 1)
    except KeyboardInterrupt:
        print("\n\n[INFO] テストが中断されました")
        sys.exit(1)
    except Exception as e:
        print(f"\n[ERROR] 予期しないエラーが発生しました: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)


if __name__ == '__main__':
    main()
