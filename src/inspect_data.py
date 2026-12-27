from pathlib import Path
import pandas as pd

RAW_DIR = Path("data/raw")

for csv_file in sorted(RAW_DIR.glob("*.csv")):
    df = pd.read_csv(csv_file)
    print("=" * 60)
    print(f"FILE: {csv_file.name}")
    print(f"Shape: {df.shape[0]:,} rows x {df.shape[1]} columns")
    print("Columns:", list(df.columns))

    nulls = df.isna().sum()
    nulls = nulls[nulls > 0].sort_values(ascending=False)
    if not nulls.empty:
        print("Missing values (top 5):")
        for col, count in nulls.head(5).items():
            pct = (count / len(df)) * 100
            print(f"  - {col}: {count:,} ({pct:.1f}%)")
    else:
        print("Missing values: None")