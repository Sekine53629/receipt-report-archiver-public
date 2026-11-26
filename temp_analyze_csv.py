import csv
import sys
from pathlib import Path

# CSVファイルを読み込んでヘッダーとサンプル行を表示
PROJECT_ROOT = Path(__file__).resolve().parent
csv_path = PROJECT_ROOT / "sample_data" / "csv_y_converted.csv"

with open(csv_path, 'r', encoding='utf-8-sig') as f:
    reader = csv.DictReader(f)
    headers = reader.fieldnames

    print("=== CSV Headers ===")
    for i, h in enumerate(headers):
        print(f"{i}: {h}")

    print("\n=== First 5 Rows ===")
    for i, row in enumerate(reader):
        if i >= 5:
            break
        print(f"\nRow {i}:")
        for key in ['ファイル名*2', 'ファイル名＊1', 'コード名', 'コード', '内容']:
            if key in row:
                print(f"  {key}: {row[key]}")
