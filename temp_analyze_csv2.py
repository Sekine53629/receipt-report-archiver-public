import csv
import json
from pathlib import Path

# CSVファイルを読み込んで、ファイル名パターンに関する情報を抽出
PROJECT_ROOT = Path(__file__).resolve().parent
csv_path = PROJECT_ROOT / "sample_data" / "csv_y_converted.csv"
output_path = PROJECT_ROOT / "csv_analysis.json"

with open(csv_path, 'r', encoding='utf-8-sig') as f:
    reader = csv.DictReader(f)
    headers = list(reader.fieldnames)

    # ファイル名関連の列を探す
    filename_cols = [h for h in headers if 'ファイル' in h or 'File' in h.upper()]

    # 全行を読み込んで、ファイル名パターンがある行を抽出
    patterns = []
    for i, row in enumerate(reader):
        row_data = {}
        has_data = False
        for col in filename_cols:
            if row.get(col):
                row_data[col] = row[col]
                has_data = True

        # コード関連の列も含める
        for key in ['コード名', 'コード', '内容', '名称']:
            if key in row and row[key]:
                row_data[key] = row[key]
                has_data = True

        if has_data:
            row_data['row_number'] = i
            patterns.append(row_data)

    result = {
        'headers': headers,
        'filename_columns': filename_cols,
        'pattern_rows': patterns[:100]  # 最初の100行のみ
    }

    with open(output_path, 'w', encoding='utf-8') as out:
        json.dump(result, out, ensure_ascii=False, indent=2)

print(f"Analysis saved to {output_path}")
print(f"Found {len(patterns)} rows with data")
