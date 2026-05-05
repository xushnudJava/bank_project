import pandas as pd
import numpy as np

RAW_PATH = "messy_bank_dataset_127k.csv"
CLEAN_PATH = "clean_bank_dataset.csv"
REPORT_PATH = "data_quality_report.txt"

# 1) Load
df = pd.read_csv(RAW_PATH)

# 2) Basic shape
initial_rows, initial_cols = df.shape

# 3) Standardize empty strings -> NaN
df = df.replace(r"^\s*$", np.nan, regex=True)

# 4) Trim whitespace for object columns
for col in df.select_dtypes(include="object").columns:
    df[col] = df[col].astype("string").str.strip()

# 5) Normalize common categorical columns (lowercase then title for consistent look)
to_title = [
    "city","country","account_type","transaction_type","merchant",
    "loan_type","loan_status","card_type","card_status","kyc_status","risk_level","currency"
]
for col in to_title:
    if col in df.columns:
        df[col] = df[col].astype("string").str.lower().str.strip()
        # currency should be uppercase
        if col == "currency":
            df[col] = df[col].str.upper()
        else:
            df[col] = df[col].str.title()

# 6) Fix obvious invalid values
if "email" in df.columns:
    df["email"] = df["email"].where(df["email"].str.contains(r"^[^@\s]+@[^@\s]+\.[^@\s]+$", na=False), np.nan)

if "phone" in df.columns:
    # keep only +998XXXXXXXXX pattern, else NaN
    df["phone"] = df["phone"].where(df["phone"].str.match(r"^\+998\d{9}$", na=False), np.nan)

# 7) Parse dates
date_cols = ["birth_date","account_open_date","transaction_date","card_expiry","last_login"]
for col in date_cols:
    if col in df.columns:
        df[col] = pd.to_datetime(df[col], errors="coerce")

# 8) Numeric sanity
num_cols = ["account_balance","transaction_amount","loan_amount","credit_score"]
for col in num_cols:
    if col in df.columns:
        df[col] = pd.to_numeric(df[col], errors="coerce")

# Credit score bounds
if "credit_score" in df.columns:
    df.loc[(df["credit_score"] < 300) | (df["credit_score"] > 850), "credit_score"] = np.nan

# 9) Remove exact duplicates
dup_before = df.duplicated().sum()
df = df.drop_duplicates()
dup_after = df.duplicated().sum()

# 10) Missing report
missing = df.isna().mean().sort_values(ascending=False)

# Save cleaned
df.to_csv(CLEAN_PATH, index=False)

# Write report
final_rows, final_cols = df.shape
with open(REPORT_PATH, "w", encoding="utf-8") as f:
    f.write(f"INITIAL: rows={initial_rows}, cols={initial_cols}\n")
    f.write(f"FINAL:   rows={final_rows}, cols={final_cols}\n\n")
    f.write(f"Exact duplicates before drop: {dup_before}\n")
    f.write(f"Exact duplicates after drop:  {dup_after}\n\n")
    f.write("Missing rate by column (top 20):\n")
    f.write(missing.head(20).to_string())
    f.write("\n")

print("✅ Done!")
print(f"Clean file:   {CLEAN_PATH}")
print(f"Report file:  {REPORT_PATH}")
print(f"Rows: {initial_rows} -> {final_rows} (removed {initial_rows-final_rows})")
