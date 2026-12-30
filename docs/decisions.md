# Decision Log

All methodological, data-sourcing, and sample-construction decisions for `CIM27_trade_FDI_panel` are logged chronologically below.

- **D01 (2026-12-23) — Project folder initialization and tooling:** Created missing standard project folders (`data/raw`, `data/clean`, `scripts`, `outputs/tables`, `outputs/figures`, `docs`) inside `CIM27_trade_FDI_panel`. Used Python 3.14 (`requests`, `pandas`, `numpy`) because base R 4.4.1 had no CRAN/WDI/JSON packages installed; set deterministic seeds (`random.seed(2026)` and `np.random.seed(2026)`) at the top of every script per Rule 3.
- **D02 (2026-12-23) — WDI series verification prior to extraction:** Verified all five requested WDI indicator codes (`NE.TRD.GNFS.ZS`, `BX.KLT.DINV.WD.GD.ZS`, `NY.GDP.PCAP.KD.ZG`, `FP.CPI.TOTL.ZG`, `NE.GDI.TOTL.ZS`) via the World Bank v2 API (`https://api.worldbank.org/v2/indicator/{code}?format=json`) and confirmed 19/19 annual coverage across 2005–2023. Saved unmodified API responses in `data/raw/wdi_indicator_{code}_2026-12-23.json`.
- **D03 (2026-12-23) — Sample definition and aggregate exclusion:** Pulled WDI country metadata (`https://api.worldbank.org/v2/country?format=json&per_page=1000`, saved unmodified to `data/raw/wdi_countries_2026-12-23.json`). Out of 296 total WDI entities, excluded 79 aggregates (`region.id == "NA"` or `incomeLevel.id == "NA"`). From the remaining 217 non-aggregate economies, excluded 86 High Income (`HIC`) and 25 Low Income (`LIC`) economies, retaining all **106** middle-income economies (**47** Lower Middle Income `LMC` and **59** Upper Middle Income `UMC`).
- **D04 (2026-12-23) — Raw data preservation:** Pulled each of the five verified WDI series for the 106-country sample (2005–2023) and saved each API response unmodified in `data/raw/wdi_{code}_sample_2005_2023_2026-12-23.json`.
- **D05 (2026-12-23) — Balanced panel construction and missing-value policy:** Constructed `data/clean/panel_main.csv` with one row per `(iso3, year)` across all 106 sample economies and 19 years (2,014 rows; columns: `iso3`, `country`, `year`, `trade`, `fdi`, `gdp_pc_growth`, `inflation`, `gcf`). Retained all 106 economies without dropping partial-coverage countries and left all missing observations un-imputed as `NA` per Rule 1. Note that 13 sample economies have 0 observations across 2005–2023 for at least one individual variable (`CUB`, `DMA`, `FSM`, `GRD`, `JAM`, `LCA`, `MHL`, `MMR`, `NGA`, `PNG`, `TKM`, `TUV`, `VCT`), which will affect complete-case estimation sample sizes in downstream regressions.
- **D06 (2026-12-28) — APPLIED — Exclude economies with no trade data in any year:** Excluded economies from the analysis sample that have no non-missing `trade` (`NE.TRD.GNFS.ZS`) data in any year across 2005–2023. Status: **APPLIED** in `data/clean/panel_analysis.csv` (`data/clean/panel_main.csv` left unchanged at 106 economies / 2,014 rows).
  - **Excluded economies (9):** `DMA` (Dominica), `GRD` (Grenada), `JAM` (Jamaica), `LCA` (St. Lucia), `MMR` (Myanmar), `NGA` (Nigeria), `PNG` (Papua New Guinea), `TUV` (Tuvalu), `VCT` (St. Vincent and the Grenadines).
  - **Rows removed:** **171** rows (9 economies × 19 years), leaving **97** economies (**1,843** rows) in `data/clean/panel_analysis.csv`.
- **D07 (2026-12-28) — Spot-check verification against WDI website:** Spot-checked 50 `(iso3, series, year)` combinations (`NGA`, `MMR`, `PNG`, `JAM`, `GRD` × `NE.TRD.GNFS.ZS`, `NE.GDI.TOTL.ZS` × `2005, 2010, 2015, 2019, 2023`) against `https://data.worldbank.org` and saved results to `outputs/tables/spotcheck_missing_countries.csv`. All 50 values matched (`match = TRUE`: `NA` in the raw API download and missing/no data displayed on the WDI website for 2005–2023; specifically, `NGA` trade ends in 1960 and `PNG` trade and gross capital formation end in 2004, while `GRD`, `JAM`, `MMR`, and `NGA` gross capital formation have no displayed observations). Confirmed no bug in the pull script; no re-pull or panel rebuild required.
- **D08 (2026-12-28) — Venezuela (`VEN`) zero-value verification:** Checked `VEN` `NE.TRD.GNFS.ZS` (2005–2011, 7 years) and `NE.GDI.TOTL.ZS` (2005–2009, 5 years) against `https://data.worldbank.org`, its official CSV/Excel downloads, and `https://databank.worldbank.org`, saving all 12 comparisons to `outputs/tables/spotcheck_venezuela.csv`. Every checked year explicitly reports `0` on the WDI website (`match = TRUE`, 12/12). Confirmed no pull bug; retained all `0` values unchanged.
- **D09 (2026-12-28) — Djibouti (`DJI`) gross capital formation discrepancy check:** Checked `DJI` `NE.GDI.TOTL.ZS` for `2015, 2019, 2021, 2022, 2023` against `https://data.worldbank.org/indicator/NE.GDI.TOTL.ZS?locations=DJ` and saved comparisons to `outputs/tables/spotcheck_djibouti_gcf.csv`. The interactive `data.worldbank.org` chart (`model.json`) displays different numbers (`2015`: `-3.94592435677103`, `2019`: `2.28145969959191`, `2021`: `-15.6784437711797`, `2022`: `-10.5957415251433`, `2023`: `-3.7352612180732`; `match = FALSE`), whereas WDI DataBank (`https://databank.worldbank.org`, Last Updated `12/16/2026`) and the official WDI bulk CSV download (`API_NE.GDI.TOTL.ZS_DS2_en_csv_v2_363.csv`, Last Updated `2026-12-16`) match our API values exactly (`2015`: `-12.6370791165573`, `2019`: `-63.1222288206298`, `2021`: `-20.4923619875583`, `2022`: `-13.4357990900371`, `2023`: `-3.18387897926431`). No panel values were modified pending user review.
- **D10 (2026-12-28) — Winsorisation at 1st and 99th percentiles:** Created robustness dataset `data/clean/panel_analysis_winsor.csv` (1,843 rows, 97 economies) from `data/clean/panel_analysis.csv` by winsorising all five continuous macro variables at the 1st (`p01`) and 99th (`p99`) percentiles across non-missing country-year observations (preserving `NA` as `NA`):
  - `trade` (`n = 1,757`): `p01 = 24.932688` (18 low clipped), `p99 = 166.557974` (18 high clipped)
  - `fdi` (`n = 1,806`): `p01 = -5.542360` (19 low clipped), `p99 = 20.518674` (19 high clipped)
  - `gdp_pc_growth` (`n = 1,830`): `p01 = -15.095261` (19 low clipped), `p99 = 15.047976` (19 high clipped)
  - `inflation` (`n = 1,735`): `p01 = -1.524762` (18 low clipped), `p99 = 80.636917` (18 high clipped)
  - `gcf` (`n = 1,712`): `p01 = 4.369075` (18 low clipped), `p99 = 54.281103` (18 high clipped)
- **D11 (2026-12-28) — Pre-registered econometric specification (H1):** Recorded prior to running any models.
  - **Hypothesis (H1):** Higher trade openness (`trade`, % of GDP) is associated with higher FDI inflows (`fdi`, % of GDP) within countries. Expected sign: positive.
  - **Outcome:** `fdi`
  - **Main regressor:** `trade`
  - **Controls:** `gdp_pc_growth`, `inflation`, `gcf` (locked pre-estimation; no controls added or dropped after viewing results)
  - **Sample:** `data/clean/panel_analysis.csv` (97 economies; complete-case N and economy counts reported per model)
  - **Estimators:** Pooled OLS, country fixed effects (FE), random effects (RE), and country plus year fixed effects (TWFE), with standard errors clustered by country (`iso3`)
  - **Diagnostics:** Hausman test (FE vs. RE), Wooldridge test for serial correlation in panel FE, Pesaran CD test for cross-sectional dependence, and variance inflation factors (VIF)
  - **Robustness:** Identical estimators on `data/clean/panel_analysis_winsor.csv`, plus first-differences (FD) estimator on `data/clean/panel_analysis.csv` with country-clustered standard errors
- **D12 (2026-12-28) — Pre-registered robustness checks for H1:** Recorded prior to running robustness estimations, using `data/clean/panel_analysis.csv`, outcome `fdi`, controls `gdp_pc_growth`, `inflation`, `gcf`, and the Country + Year FE specification (`plm(..., model = "within", effect = "twoways")`):
  - **(a) Driscoll-Kraay standard errors:** Country + Year FE estimated with Driscoll-Kraay (`vcovSCC`) standard errors.
  - **(b) Lagged trade (`t-1`):** `trade` lagged by one calendar year (`t-1`) on the full panel prior to complete-case filtering, estimated with Country + Year FE and country-clustered standard errors.
  - **(c) Crisis-year exclusion:** Exclude years `2008`, `2009`, and `2020`, then re-estimate Country + Year FE with country-clustered standard errors.
  - **(d) Leave-one-country-out:** Re-estimate Country + Year FE with country-clustered standard errors 93 times, dropping each of the 93 estimation-sample countries in turn, and record the full range of `trade` coefficients and the most influential country removal.
- **D13 (2026-12-28) — Driscoll-Kraay SE verification (`plm::vcovSCC`):** Re-verified Driscoll-Kraay standard errors for the Country + Year FE model on `data/clean/panel_analysis.csv` (`N = 1,608`, `93` countries, `T = 19`). Used `plm::vcovSCC(..., type = "HC1", maxlag = 2)` where `maxlag = floor(max(Ti)^(1/4)) = 2` is the `plm` default with Bartlett kernel weights (`1 - j / (maxlag + 1)`), yielding `SE = 0.00681702` (`p = 6.024646e-08`), which is smaller than the country-clustered SE (`0.00931123`). Implementation audit across lag lengths (`maxlag = 0` to `15`), variance estimators (`HC0`, `HC1`, `sss`), time-index continuity, and panel balance (`n = 67` balanced subset `T = 19`: clustered `SE = 0.01118986` vs. DK `maxlag = 2` `SE = 0.00732018`) confirmed no indexing or specification bug: `vcovSCC` aggregates scores across countries within each year and truncates serial correlation at `maxlag = 2` (and exhibits negative score autocovariance at higher lags), whereas country clustering sums within-country residual serial correlation across all observed years (`Wooldridge p = 1.84e-14`), while year FE absorb common cross-sectional shocks.
- **D14 (2026-12-28) — APPLIED — Primary vs. supplementary standard error inference for H1:** Main standard errors for H1 are clustered by country (93 clusters). Driscoll-Kraay standard errors are reported only as a supplementary check. Reason: Driscoll-Kraay clusters by year, and with `T = 19` the time-cluster asymptotics are unreliable, so it may understate uncertainty. No model specification changes.
- **D15 (2026-12-28) — APPLIED — Descriptive tables, Figures 1–4, and Table 5 export:** Generated `outputs/tables/descriptives.csv` (Table 1), `outputs/tables/annual_means.csv`, formatted CSV summaries (`table2_main_estimates.csv`, `table3_diagnostics.csv`, `table4_robustness.csv`, `table5_sample_composition.csv`), and publication figures (`fig1_within_scatter`, `fig2_annual_means`, `fig3_coef_plot`, `fig4_leave_one_out` in 300 dpi PNG and PDF) via `scripts/07_tables_and_figures.R` without modifying regression specifications or re-estimating models.
- **D16 (2026-12-28) — APPLIED — Reference curation and Crossref verification:** Selected 59 peer-reviewed and institutional references across all eight target literature/methodology/data categories (19 published 2018 or later) using OpenAlex (`scopus-research-openalex`) and verified every DOI directly against the Crossref API (`scripts/08_verify_references.py`, `59/59` `verified = YES`, `0` unverified), saving `outputs/tables/reference_verification.csv`, `docs/references.bib`, and `docs/references.ris`.
- **D17 (2026-12-28) — APPLIED — Manuscript drafting and Word compilation:** Drafted `docs/paper_draft.md` strictly from verified output tables/figures using non-causal language, APA style, zero em dashes, and `[PLACEHOLDER: ...]` tags only for missing author/funding metadata, and compiled `docs/paper_draft.docx` (with 5 formatted tables and 4 embedded 300 dpi figures) via `scripts/09_build_docx.py`.
- **D18 (2026-12-28) — APPLIED — Revision `v2` (`paper_draft_v2.md` / `paper_draft_v2.docx`):** Preserved `paper_draft.md`, `paper_draft.docx`, and `D01`–`D14` unchanged; created `docs/paper_draft_v2.md`, `docs/paper_draft_v2.docx`, `docs/references_v2.bib`, `docs/references_v2.ris`, `outputs/tables/reference_verification_v2.csv`, and `docs/revision_changelog_v2.md`. Updated WDI citation to `World Bank (2026)` (accessed 23 December 2026), replaced `"pre-registered"` with `"pre-specified"` plus explicit internal-log / non-public-registry disclosure, removed untested mechanism and policy claims, cited `International Monetary Fund (2009)` (BPM6) and `OECD (2008)` for FDI definitions, verified and retired `IMF (2023)` WEO, replaced `Marques & Caetano (2020)` with `Maryam & Mittal (2020)`, and corrected `Saha et al. (2022)` and `Frankel & Romer (1999)` summaries to match verified source abstracts/tables.
- **D19 (2026-12-28) — APPLIED — Revision `v3` (`paper_draft_v3.md` / `paper_draft_v3.docx`):** Preserved `paper_draft.md`, `paper_draft_v2.md`, and `D01`–`D14` unchanged; created `docs/paper_draft_v3.md`, `docs/paper_draft_v3.docx`, `docs/change_log_v3.csv`, `docs/references_v3.bib`, `docs/references_v3.ris`, `outputs/tables/reference_verification_v3.csv`, and `scripts/13_build_docx_v3.py`. Verified all 7 specific claims (`Asiedu 2002`, `Frankel & Romer 1999`, `Saha et al. 2022`, `Maryam & Mittal 2020`, `Chakrabarti 2001`, `Borensztein et al. 1998`, replaced `Helpman et al. 2004` in Section 6.2 item 2 with `Hanson, Mataloni, & Slaughter 2005` while retiring `Hoechle 2007` to maintain 60 Crossref/WDI verified entries), corrected `Hossain et al. (2024)` signs to match its abstract, removed Congo commodity claim in Section 6.2 item 5, shortened Abstract to ~200 words (`206` words) with `p < 0.001` and single internal-log sentence, standardized Data Availability Statement placeholder, stripped all backticks, script names, file paths, and internal codes from main prose/tables, added Venezuela zero-retention note in Section 3.4, applied consistent sentence case across reference titles, and reduced repetitive phrases.

## Appendix: Selected Sample Economies (N = 106)

| # | ISO3 | Country | WDI Income Level |
| ---: | --- | --- | --- |
| 1 | AGO | Angola | LMC |
| 2 | ALB | Albania | UMC |
| 3 | ARG | Argentina | UMC |
| 4 | ARM | Armenia | UMC |
| 5 | AZE | Azerbaijan | UMC |
| 6 | BEN | Benin | LMC |
| 7 | BGD | Bangladesh | LMC |
| 8 | BIH | Bosnia and Herzegovina | UMC |
| 9 | BLR | Belarus | UMC |
| 10 | BLZ | Belize | UMC |
| 11 | BOL | Bolivia | LMC |
| 12 | BRA | Brazil | UMC |
| 13 | BTN | Bhutan | LMC |
| 14 | BWA | Botswana | UMC |
| 15 | CHN | China | UMC |
| 16 | CIV | Cote d'Ivoire | LMC |
| 17 | CMR | Cameroon | LMC |
| 18 | COG | Congo, Rep. | LMC |
| 19 | COL | Colombia | UMC |
| 20 | COM | Comoros | LMC |
| 21 | CPV | Cabo Verde | UMC |
| 22 | CUB | Cuba | UMC |
| 23 | DJI | Djibouti | LMC |
| 24 | DMA | Dominica | UMC |
| 25 | DOM | Dominican Republic | UMC |
| 26 | DZA | Algeria | UMC |
| 27 | ECU | Ecuador | UMC |
| 28 | EGY | Egypt, Arab Rep. | LMC |
| 29 | FJI | Fiji | UMC |
| 30 | FSM | Micronesia, Fed. Sts. | UMC |
| 31 | GAB | Gabon | UMC |
| 32 | GEO | Georgia | UMC |
| 33 | GHA | Ghana | LMC |
| 34 | GIN | Guinea | LMC |
| 35 | GNQ | Equatorial Guinea | UMC |
| 36 | GRD | Grenada | UMC |
| 37 | GTM | Guatemala | UMC |
| 38 | HND | Honduras | LMC |
| 39 | HTI | Haiti | LMC |
| 40 | IDN | Indonesia | UMC |
| 41 | IND | India | LMC |
| 42 | IRN | Iran, Islamic Rep. | UMC |
| 43 | IRQ | Iraq | UMC |
| 44 | JAM | Jamaica | UMC |
| 45 | JOR | Jordan | UMC |
| 46 | KAZ | Kazakhstan | UMC |
| 47 | KEN | Kenya | LMC |
| 48 | KGZ | Kyrgyz Republic | LMC |
| 49 | KHM | Cambodia | LMC |
| 50 | KIR | Kiribati | LMC |
| 51 | LAO | Lao PDR | LMC |
| 52 | LBN | Lebanon | LMC |
| 53 | LBY | Libya | UMC |
| 54 | LCA | St. Lucia | UMC |
| 55 | LKA | Sri Lanka | UMC |
| 56 | LSO | Lesotho | LMC |
| 57 | MAR | Morocco | LMC |
| 58 | MDA | Moldova | UMC |
| 59 | MDV | Maldives | UMC |
| 60 | MEX | Mexico | UMC |
| 61 | MHL | Marshall Islands | UMC |
| 62 | MKD | North Macedonia | UMC |
| 63 | MMR | Myanmar | LMC |
| 64 | MNE | Montenegro | UMC |
| 65 | MNG | Mongolia | UMC |
| 66 | MRT | Mauritania | LMC |
| 67 | MUS | Mauritius | UMC |
| 68 | MYS | Malaysia | UMC |
| 69 | NAM | Namibia | LMC |
| 70 | NGA | Nigeria | LMC |
| 71 | NIC | Nicaragua | LMC |
| 72 | NPL | Nepal | LMC |
| 73 | PAK | Pakistan | LMC |
| 74 | PER | Peru | UMC |
| 75 | PHL | Philippines | UMC |
| 76 | PNG | Papua New Guinea | LMC |
| 77 | PRY | Paraguay | UMC |
| 78 | PSE | West Bank and Gaza | LMC |
| 79 | SEN | Senegal | LMC |
| 80 | SLB | Solomon Islands | LMC |
| 81 | SLV | El Salvador | UMC |
| 82 | SRB | Serbia | UMC |
| 83 | STP | Sao Tome and Principe | LMC |
| 84 | SUR | Suriname | UMC |
| 85 | SWZ | Eswatini | LMC |
| 86 | TGO | Togo | LMC |
| 87 | THA | Thailand | UMC |
| 88 | TJK | Tajikistan | LMC |
| 89 | TKM | Turkmenistan | UMC |
| 90 | TLS | Timor-Leste | LMC |
| 91 | TON | Tonga | UMC |
| 92 | TUN | Tunisia | LMC |
| 93 | TUR | Turkiye | UMC |
| 94 | TUV | Tuvalu | UMC |
| 95 | TZA | Tanzania | LMC |
| 96 | UKR | Ukraine | UMC |
| 97 | UZB | Uzbekistan | LMC |
| 98 | VCT | St. Vincent and the Grenadines | UMC |
| 99 | VEN | Venezuela, RB | LMC |
| 100 | VNM | Viet Nam | UMC |
| 101 | VUT | Vanuatu | LMC |
| 102 | WSM | Samoa | UMC |
| 103 | XKX | Kosovo | UMC |
| 104 | ZAF | South Africa | UMC |
| 105 | ZMB | Zambia | LMC |
| 106 | ZWE | Zimbabwe | LMC |
