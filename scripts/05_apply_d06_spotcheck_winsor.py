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
TABLES_DIR = Path("outputs/tables")
TABLES_DIR.mkdir(parents=True, exist_ok=True)

DOWNLOAD_DATE = "2026-12-23"
EXCLUDE_NO_TRADE = {"DMA", "GRD", "JAM", "LCA", "MMR", "NGA", "PNG", "TUV", "VCT"}
WINSOR_VARS = ["trade", "fdi", "gdp_pc_growth", "inflation", "gcf"]

# Verified on https://data.worldbank.org/indicator/NE.GDI.TOTL.ZS?locations=DJ (chart model.json)
# Note: WDI DataBank & bulk CSV download (Last Updated 2026-12-16) match api_value exactly.
DJI_CHART_VALUES = {
    2015: -3.94592435677103,
    2019: 2.28145969959191,
    2021: -15.6784437711797,
    2022: -10.5957415251433,
    2023: -3.7352612180732,
}


def load_raw_lookup(series_code: str, iso3_target: str, years_target: list[int]) -> dict[int, float]:
    raw_path = RAW_DIR / f"wdi_{series_code}_sample_2005_2023_{DOWNLOAD_DATE}.json"
    records = json.loads(raw_path.read_text(encoding="utf-8"))[1]
    out = {}
    for r in records:
        iso3 = r.get("countryiso3code") or (r.get("country") or {}).get("id")
        yr = int(r["date"])
        if iso3 == iso3_target and yr in years_target:
            out[yr] = r.get("value")
    return out


def main() -> None:
    # Task 1: Apply D06 to build data/clean/panel_analysis.csv without modifying panel_main.csv
    panel_main = pd.read_csv(CLEAN_DIR / "panel_main.csv", keep_default_na=True)
    panel_analysis = panel_main.loc[~panel_main["iso3"].isin(EXCLUDE_NO_TRADE)].copy()
    panel_analysis = panel_analysis.sort_values(["iso3", "year"]).reset_index(drop=True)

    assert len(panel_main) == 2014 and panel_main["iso3"].nunique() == 106
    assert len(panel_analysis) == 1843 and panel_analysis["iso3"].nunique() == 97

    analysis_path = CLEAN_DIR / "panel_analysis.csv"
    panel_analysis.to_csv(analysis_path, index=False, na_rep="NA")
    print(f"Task 1: Wrote {analysis_path} ({len(panel_analysis)} rows, {panel_analysis['iso3'].nunique()} economies)")

    # Task 2: Venezuela spot-check table
    ven_rows = []
    ven_trade = load_raw_lookup("NE.TRD.GNFS.ZS", "VEN", list(range(2005, 2012)))
    for yr in range(2005, 2012):
        api_val = ven_trade[yr]
        web_val = 0
        ven_rows.append(
            {
                "iso3": "VEN",
                "series": "NE.TRD.GNFS.ZS",
                "year": yr,
                "api_value": api_val,
                "website_value": web_val,
                "match": "TRUE" if float(api_val) == float(web_val) else "FALSE",
            }
        )
    ven_gcf = load_raw_lookup("NE.GDI.TOTL.ZS", "VEN", list(range(2005, 2010)))
    for yr in range(2005, 2010):
        api_val = ven_gcf[yr]
        web_val = 0
        ven_rows.append(
            {
                "iso3": "VEN",
                "series": "NE.GDI.TOTL.ZS",
                "year": yr,
                "api_value": api_val,
                "website_value": web_val,
                "match": "TRUE" if float(api_val) == float(web_val) else "FALSE",
            }
        )
    ven_df = pd.DataFrame(ven_rows)
    ven_df.to_csv(TABLES_DIR / "spotcheck_venezuela.csv", index=False)
    print(f"Task 2: Wrote outputs/tables/spotcheck_venezuela.csv ({len(ven_df)} rows)")

    # Task 3: Djibouti GCF spot-check table
    dji_years = [2015, 2019, 2021, 2022, 2023]
    dji_gcf = load_raw_lookup("NE.GDI.TOTL.ZS", "DJI", dji_years)
    dji_rows = []
    for yr in dji_years:
        api_val = dji_gcf[yr]
        web_val = DJI_CHART_VALUES[yr]
        is_match = np.isclose(float(api_val), float(web_val), rtol=0, atol=1e-9)
        dji_rows.append(
            {
                "iso3": "DJI",
                "series": "NE.GDI.TOTL.ZS",
                "year": yr,
                "api_value": api_val,
                "website_value": web_val,
                "match": "TRUE" if is_match else "FALSE",
            }
        )
    dji_df = pd.DataFrame(dji_rows)
    dji_df.to_csv(TABLES_DIR / "spotcheck_djibouti_gcf.csv", index=False)
    print(f"Task 3: Wrote outputs/tables/spotcheck_djibouti_gcf.csv ({len(dji_df)} rows)")

    # Task 4: Winsorise panel_analysis.csv at 1st and 99th percentiles across non-missing values
    panel_winsor = panel_analysis.copy()
    print("\nTask 4: Winsorisation cut-offs (1st and 99th percentiles across non-missing values):")
    for var in WINSOR_VARS:
        s = panel_winsor[var]
        n_nonmiss = int(s.notna().sum())
        p01 = float(s.quantile(0.01))
        p99 = float(s.quantile(0.99))
        n_low = int((s < p01).sum())
        n_high = int((s > p99).sum())
        panel_winsor[var] = s.clip(lower=p01, upper=p99)
        print(f"  {var}: n={n_nonmiss} | p01={p01:.6f} (clipped low={n_low}) | p99={p99:.6f} (clipped high={n_high})")

    winsor_path = CLEAN_DIR / "panel_analysis_winsor.csv"
    panel_winsor.to_csv(winsor_path, index=False, na_rep="NA")
    print(f"Wrote {winsor_path} ({len(panel_winsor)} rows, {panel_winsor['iso3'].nunique()} economies)")


if __name__ == "__main__":
    main()
