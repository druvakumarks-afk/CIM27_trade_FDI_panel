import json
import random
from datetime import date
from pathlib import Path

import numpy as np
import requests

# Rule 3: Seed set at the top of every script
random.seed(2026)
np.random.seed(2026)

INDICATORS = [
    ("NE.TRD.GNFS.ZS", "trade, % of GDP"),
    ("BX.KLT.DINV.WD.GD.ZS", "FDI net inflows, % of GDP"),
    ("NY.GDP.PCAP.KD.ZG", "GDP per capita growth, annual %"),
    ("FP.CPI.TOTL.ZG", "inflation, consumer prices, annual %"),
    ("NE.GDI.TOTL.ZS", "gross capital formation, % of GDP"),
]

RAW_DIR = Path("data/raw")
RAW_DIR.mkdir(parents=True, exist_ok=True)
DOWNLOAD_DATE = date.today().isoformat()


def main() -> None:
    session = requests.Session()
    all_ok = True

    for code, expected_desc in INDICATORS:
        meta_url = f"https://api.worldbank.org/v2/indicator/{code}?format=json"
        resp = session.get(meta_url, timeout=30)
        resp.raise_for_status()

        raw_meta_path = RAW_DIR / f"wdi_indicator_{code}_{DOWNLOAD_DATE}.json"
        raw_meta_path.write_bytes(resp.content)

        payload = resp.json()
        if not isinstance(payload, list) or len(payload) < 2 or not payload[1]:
            print(f"[MISSING/INVALID] {code} ({expected_desc}): payload={payload}")
            all_ok = False
            continue

        info = payload[1][0]
        returned_id = info.get("id")
        name = info.get("name")
        source = info.get("source", {}).get("value")
        print(f"[OK] {code} -> id={returned_id} | name={name} | source={source}")
        if returned_id != code:
            print(f"  WARNING: returned id {returned_id} != requested {code}")
            all_ok = False

        # Check year-by-year global/sample availability count (non-null across all economies) 2005-2023
        # Pulls minimal page metadata or check sample years via API
        cov_url = (
            f"https://api.worldbank.org/v2/country/all/indicator/{code}"
            f"?date=2005:2023&format=json&per_page=10000"
        )
        cov_resp = session.get(cov_url, timeout=60)
        cov_resp.raise_for_status()
        cov_data = cov_resp.json()
        if not isinstance(cov_data, list) or len(cov_data) < 2 or cov_data[1] is None:
            print(f"  [NO DATA] {code} returned no records for 2005:2023")
            all_ok = False
            continue

        meta_page = cov_data[0]
        records = cov_data[1]
        total_records = meta_page.get("total")
        if meta_page.get("pages", 1) > 1:
            print(f"  WARNING: pagination > 1 ({meta_page.get('pages')}), total={total_records}")

        non_null_by_year = {}
        for rec in records:
            yr = rec.get("date")
            if rec.get("value") is not None:
                non_null_by_year[yr] = non_null_by_year.get(yr, 0) + 1

        years_present = sorted(non_null_by_year.keys())
        total_non_null = sum(non_null_by_year.values())
        print(
            f"  2005-2023 coverage: {len(years_present)}/19 years with non-null data "
            f"(min={years_present[0] if years_present else None}, max={years_present[-1] if years_present else None}, "
            f"total non-null rows across all WDI entities={total_non_null}/{len(records)})"
        )

    if not all_ok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
