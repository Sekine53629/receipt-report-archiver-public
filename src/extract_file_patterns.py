#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Extract file naming patterns from CSV"""

import sys
from pathlib import Path

import pandas as pd

PROJECT_ROOT = Path(__file__).resolve().parent.parent
csv_path = PROJECT_ROOT / "sample_data" / "csv_y_converted.csv"

try:
    df = pd.read_csv(csv_path, encoding='utf-8-sig')

    # Filter rows with file patterns
    df_files = df[df['ファイル名*2'].notna() & df['ファイル名*2'].str.contains(r'^(RT|MT)', na=False)]

    # Extract relevant columns
    result = df_files[['名称', 'ファイル名*2']].copy()

    print("=" * 80)
    print("  File Naming Patterns from CSV")
    print("=" * 80)
    print()

    for idx, row in result.iterrows():
        name = row['名称']
        pattern = row['ファイル名*2']
        print(f"{name:30s} : {pattern}")

    print()
    print(f"Total: {len(result)} file patterns found")

except Exception as e:
    print(f"Error: {e}")
    sys.exit(1)
