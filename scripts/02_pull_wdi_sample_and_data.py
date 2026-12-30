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
    "NE.TRD.GNFS.ZS",
    "BX.KLT.DINV.WD.GD.ZS",
    "NY.GDP.PCAP.KD.ZG",
    "FP.CPI.TOTL.ZG",
    "NE.GDI.TOTL.ZS",
]

RAW_DIR = Path("data/raw")
RAW_DIR.mkdir(parents=True, exist_ok=True)
DOWNLOAD_DATE = date.today().isoformat()


def fetch_and_save(session: requests.Session, url: str, out_path: Path) -> list:
    resp = session.get(url, timeout=60)
    resp.raise_for_status()
    out_path.write_bytes(resp.content)
    data = resp.json()
    if not isinstance(data, list) or len(data) < 2:
        raise RuntimeError(f"Unexpected API response from {url}: {data}")
    meta = data[0]
    if meta.get("pages", 1) != 1:
        raise RuntimeError(
            f"Pagination detected ({meta.get('pages')} pages, total={meta.get('total')}) for {url}"
        )
    return data[1]


def main() -> None:
    session = requests.Session()

    # Step 2: Fetch WDI country metadata
    countries_url = "https://api.worldbank.org/v2/country?format=json&per_page=1000"
    countries_raw_path = RAW_DIR / f"wdi_countries_{DOWNLOAD_DATE}.json"
    all_entities = fetch_and_save(session, countries_url, countries_raw_path)
    print(f"Total WDI entities fetched: {len(all_entities)}")

    aggregates = []
    non_aggregates = []
    for c in all_entities:
        region_id = (c.get("region") or {}).get("id")
        income_id = (c.get("incomeLevel") or {}).get("id")
        if region_id == "NA" or income_id == "NA":
            aggregates.append(c)
        else:
            non_aggregates.append(c)

    print(f"Aggregates excluded: {len(aggregates)}")
    print(f"Non-aggregate economies: {len(non_aggregates)}")

    income_counts = {}
    for c in non_aggregates:
        inc_id = (c.get("incomeLevel") or {}).get("id")
        inc_val = (c.get("incomeLevel") or {}).get("value")
        key = f"{inc_id} ({inc_val})"
        income_counts[key] = income_counts.get(key, 0) + 1
    print("Non-aggregate income level breakdown:", income_counts)

    sample = [
        c
        for c in non_aggregates
        if (c.get("incomeLevel") or {}).get("id") in {"LMC", "UMC"}
    ]
    sample.sort(key=lambda x: x["id"])
    print(f"Selected sample (LMC + UMC, excluding aggregates): {len(sample)} economies")

    lmc_count = sum(1 for c in sample if c["incomeLevel"]["id"] == "LMC")
    umc_count = sum(1 for c in sample if c["incomeLevel"]["id"] == "UMC")
    print(f"  LMC: {lmc_count}, UMC: {umc_count}")

    iso_list = [c["id"] for c in sample]
    iso_param = ";".join(iso_list)

    # Step 3: Pull each series for the sample, 2005 to 2023
    for code in INDICATORS:
        series_url = (
            f"https://api.worldbank.org/v2/country/{iso_param}/indicator/{code}"
            f"?date=2005:2023&format=json&per_page=10000"
        )
        out_path = RAW_DIR / f"wdi_{code}_sample_2005_2023_{DOWNLOAD_DATE}.json"
        records = fetch_and_save(session, series_url, out_path)
        non_null = sum(1 for r in records if r.get("value") is not None)
        print(f"Saved {out_path.name}: {len(records)} rows ({non_null} non-null)")


if __name__ == "__main__":
    main()
