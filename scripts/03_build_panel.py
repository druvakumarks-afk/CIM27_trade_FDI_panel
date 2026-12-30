import json
import random
from pathlib import Path

import numpy as np
import pandas as pd

# Rule 3: Seed set at the top of every script
random.seed(2026)
np.random.seed(2026)

RAW_DIR = Path("data/raw")
CLEAN_DIR = Path("data/clean")
CLEAN_DIR.mkdir(parents=True, exist_ok=True)

DOWNLOAD_DATE = "2026-12-23"
YEARS = list(range(2005, 2024))

SERIES_MAP = [
    ("NE.TRD.GNFS.ZS", "trade"),
    ("BX.KLT.DINV.WD.GD.ZS", "fdi"),
    ("NY.GDP.PCAP.KD.ZG", "gdp_pc_growth"),
    ("FP.CPI.TOTL.ZG", "inflation"),
    ("NE.GDI.TOTL.ZS", "gcf"),
]


def load_sample_countries(raw_path: Path) -> pd.DataFrame:
    payload = json.loads(raw_path.read_text(encoding="utf-8"))
    entities = payload[1]
    rows = []
    for c in entities:
        region_id = (c.get("region") or {}).get("id")
        income_id = (c.get("incomeLevel") or {}).get("id")
        income_val = (c.get("incomeLevel") or {}).get("value")
        if region_id == "NA" or income_id == "NA":
            continue
        if income_id in {"LMC", "UMC"}:
            rows.append(
                {
                    "iso3": c["id"],
                    "country": c["name"],
                    "income_id": income_id,
                    "income_level": income_val,
                    "region": (c.get("region") or {}).get("value"),
                }
            )
    df = pd.DataFrame(rows).sort_values("iso3").reset_index(drop=True)
    return df


def load_series(raw_path: Path, col_name: str) -> pd.DataFrame:
    payload = json.loads(raw_path.read_text(encoding="utf-8"))
    records = payload[1]
    rows = []
    for r in records:
        iso3 = r.get("countryiso3code") or (r.get("country") or {}).get("id")
        yr = int(r["date"])
        val = r.get("value")
        rows.append({"iso3": iso3, "year": yr, col_name: float(val) if val is not None else np.nan})
    df = pd.DataFrame(rows)
    if df.duplicated(subset=["iso3", "year"]).any():
        raise ValueError(f"Duplicate (iso3, year) rows detected in {raw_path.name}")
    return df


def main() -> None:
    countries_path = RAW_DIR / f"wdi_countries_{DOWNLOAD_DATE}.json"
    sample_df = load_sample_countries(countries_path)

    # Construct full balanced country-year grid for the sample (2005-2023)
    grid = pd.MultiIndex.from_product(
        [sample_df["iso3"].tolist(), YEARS], names=["iso3", "year"]
    ).to_frame(index=False)
    panel = grid.merge(sample_df[["iso3", "country"]], on="iso3", how="left")

    for code, col_name in SERIES_MAP:
        series_path = RAW_DIR / f"wdi_{code}_sample_2005_2023_{DOWNLOAD_DATE}.json"
        s_df = load_series(series_path, col_name)
        panel = panel.merge(s_df, on=["iso3", "year"], how="left")

    cols = ["iso3", "country", "year", "trade", "fdi", "gdp_pc_growth", "inflation", "gcf"]
    panel = panel[cols].sort_values(["iso3", "year"]).reset_index(drop=True)

    # Integrity checks
    assert len(panel) == len(sample_df) * len(YEARS), "Unexpected row count"
    assert not panel.duplicated(subset=["iso3", "year"]).any(), "Duplicate country-year rows"
    assert panel[["iso3", "country", "year"]].notna().all().all(), "Null identifiers"

    out_path = CLEAN_DIR / "panel_main.csv"
    panel.to_csv(out_path, index=False, na_rep="NA")
    print(f"Wrote {out_path} ({len(panel)} rows, {panel['iso3'].nunique()} countries, {panel['year'].min()}-{panel['year'].max()})")

    # Missingness report
    n_rows = len(panel)
    print("\nMissing values per variable:")
    for _, col_name in SERIES_MAP:
        n_miss = int(panel[col_name].isna().sum())
        pct_miss = 100.0 * n_miss / n_rows
        print(f"  {col_name}: {n_miss} / {n_rows} ({pct_miss:.2f}%)")

    # Country list summary
    print("\nSample countries (LMC + UMC):")
    for idx, row in sample_df.iterrows():
        print(f"  {idx + 1:3d}. {row['iso3']} | {row['country']} | {row['income_id']}")


if __name__ == "__main__":
    main()
