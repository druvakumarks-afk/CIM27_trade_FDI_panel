import json
import random
from pathlib import Path

import numpy as np
import pandas as pd

# Rule 3: Seed set at the top of every script
random.seed(2026)
np.random.seed(2026)

RAW_DIR = Path("data/raw")
CLEAN_PANEL = Path("data/clean/panel_main.csv")
TABLES_DIR = Path("outputs/tables")
TABLES_DIR.mkdir(parents=True, exist_ok=True)

DOWNLOAD_DATE = "2026-12-23"

SPOTCHECK_COUNTRIES = ["NGA", "MMR", "PNG", "JAM", "GRD"]
SPOTCHECK_SERIES = ["NE.TRD.GNFS.ZS", "NE.GDI.TOTL.ZS"]
SPOTCHECK_YEARS = [2005, 2010, 2015, 2019, 2023]

# Verified directly on https://data.worldbank.org/indicator/{series}?locations=NG-MM-PG-JM-GD
# All 5 countries have no displayed observations on the WDI website for 2005-2023.
WEBSITE_SPOTCHECK = {
    (iso3, series, year): None
    for iso3 in SPOTCHECK_COUNTRIES
    for series in SPOTCHECK_SERIES
    for year in SPOTCHECK_YEARS
}


def build_spotcheck_table() -> pd.DataFrame:
    api_lookup = {}
    for series in SPOTCHECK_SERIES:
        raw_path = RAW_DIR / f"wdi_{series}_sample_2005_2023_{DOWNLOAD_DATE}.json"
        records = json.loads(raw_path.read_text(encoding="utf-8"))[1]
        for r in records:
            iso3 = r.get("countryiso3code") or (r.get("country") or {}).get("id")
            yr = int(r["date"])
            if iso3 in SPOTCHECK_COUNTRIES and yr in SPOTCHECK_YEARS:
                api_lookup[(iso3, series, yr)] = r.get("value")

    rows = []
    for series in SPOTCHECK_SERIES:
        for iso3 in SPOTCHECK_COUNTRIES:
            for yr in SPOTCHECK_YEARS:
                api_val = api_lookup.get((iso3, series, yr))
                web_val = WEBSITE_SPOTCHECK[(iso3, series, yr)]
                is_match = (api_val is None and web_val is None) or (api_val == web_val)
                rows.append(
                    {
                        "iso3": iso3,
                        "series": series,
                        "year": yr,
                        "api_value": "NA" if api_val is None else api_val,
                        "website_value": "NA" if web_val is None else web_val,
                        "match": "TRUE" if is_match else "FALSE",
                    }
                )
    df = pd.DataFrame(rows)
    out_path = TABLES_DIR / "spotcheck_missing_countries.csv"
    df.to_csv(out_path, index=False)
    return df


def build_outlier_table(panel: pd.DataFrame) -> pd.DataFrame:
    variables = ["fdi", "trade", "inflation", "gcf"]
    out_frames = []
    for var in variables:
        sub = panel.loc[panel[var].notna(), ["iso3", "country", "year", var]].copy()
        top10 = (
            sub.sort_values([var, "iso3", "year"], ascending=[False, True, True])
            .head(10)
            .reset_index(drop=True)
        )
        top10.insert(0, "variable", var)
        top10.insert(1, "direction", "highest")
        top10.insert(2, "rank", range(1, len(top10) + 1))
        top10 = top10.rename(columns={var: "value"})

        bot10 = (
            sub.sort_values([var, "iso3", "year"], ascending=[True, True, True])
            .head(10)
            .reset_index(drop=True)
        )
        bot10.insert(0, "variable", var)
        bot10.insert(1, "direction", "lowest")
        bot10.insert(2, "rank", range(1, len(bot10) + 1))
        bot10 = bot10.rename(columns={var: "value"})

        out_frames.extend([top10, bot10])

    outliers = pd.concat(out_frames, ignore_index=True)
    out_path = TABLES_DIR / "outliers_top_bottom.csv"
    outliers.to_csv(out_path, index=False)
    return outliers


def inspect_no_trade(panel: pd.DataFrame) -> pd.DataFrame:
    counts = panel.groupby(["iso3", "country"], as_index=False).agg(
        total_rows=("year", "count"),
        trade_non_missing=("trade", lambda s: int(s.notna().sum())),
        fdi_non_missing=("fdi", lambda s: int(s.notna().sum())),
        gdp_pc_growth_non_missing=("gdp_pc_growth", lambda s: int(s.notna().sum())),
        inflation_non_missing=("inflation", lambda s: int(s.notna().sum())),
        gcf_non_missing=("gcf", lambda s: int(s.notna().sum())),
    )
    no_trade = counts[counts["trade_non_missing"] == 0].sort_values("iso3").reset_index(drop=True)
    return no_trade


def main() -> None:
    spot_df = build_spotcheck_table()
    n_match = int((spot_df["match"] == "TRUE").sum())
    n_nomatch = int((spot_df["match"] == "FALSE").sum())
    print(f"Task 1 Spot-check: {len(spot_df)} rows | match=TRUE: {n_match} | match=FALSE: {n_nomatch}")

    panel = pd.read_csv(CLEAN_PANEL, keep_default_na=True)
    outliers_df = build_outlier_table(panel)
    print(f"\nTask 2 Outliers: {len(outliers_df)} rows saved to outputs/tables/outliers_top_bottom.csv")
    print(outliers_df.to_string(index=False))

    no_trade_df = inspect_no_trade(panel)
    print(f"\nTask 3 Economies with 0 trade observations: {len(no_trade_df)} economies, {int(no_trade_df['total_rows'].sum())} rows")
    print(no_trade_df.to_string(index=False))


if __name__ == "__main__":
    main()
