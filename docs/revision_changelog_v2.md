# Revision Change Log (`paper_draft_v2`)

- **Base file:** `docs/paper_draft.md` (kept unchanged)
- **Revised files:** `docs/paper_draft_v2.md`, `docs/paper_draft_v2.docx`, `docs/references_v2.bib`, `docs/references_v2.ris`, `outputs/tables/reference_verification_v2.csv`
- **Constraints honored:** No regressions rerun; no estimates, standard errors, p-values, sample counts, or specifications altered; `D01`–`D14` preserved unchanged.

## Summary of Fixes Applied

1. **Data citation (`World Bank, 2026`):**
   - Replaced `World Bank (2015)` in Section 1, Section 3.1, the Data Availability Statement, and the References with `World Bank (2026), World Development Indicators, accessed 23 December 2026` (`https://databank.worldbank.org/source/world-development-indicators`).
   - Removed the `World Bank (2015)` entry from the reference list.

2. **Pre-registration wording:**
   - Replaced every instance of `"pre-registered"` and `"pre-registration"` across the Abstract, Section 1, Section 4, Section 5.2, Section 5.3, Section 6.2, and Section 7 with `"pre-specified"`.
   - Added the required statement in the Abstract, Section 1, and Section 4: `"The specification was recorded in an internal decision log dated before estimation. It was not registered in a public registry."`

3. **Mechanisms stated as fact (reworded and logged):**
   - **Section 5.1 (`inflation` coefficient):** Replaced `"driven by unclipped hyperinflation rows"` with `"The inflation coefficient is sensitive to extreme values, as the winsorised estimate (p = 0.95) shows. We do not interpret it."`
   - **Section 5.3(a) and Section 6.2 item 4 (Driscoll-Kraay SEs):** Removed causal statements asserting why Driscoll-Kraay SEs are smaller; replaced with `"A possible reason is that Driscoll-Kraay relies on asymptotics in the time dimension, which is short here (T = 19). We did not test this explanation."`
   - **Section 2.4 (`Frankel & Romer, 1999`):** Checked against Frankel & Romer (1999) Section IV (Table 4). Reworded to state accurately that geographically predicted trade is positively associated with income per person and that Section IV decomposes output per worker into physical capital depth, schooling, and productivity, reporting positive IV point estimates across all three components (largest for productivity), though with relatively wide standard errors on individual channel estimates.
   - **Additional mechanism sentences softened to `"consistent with"` or `"may"`:**
     - Section 1 & Section 2.1: softened tariff-jumping, vertical, and export-platform mechanism claims to theoretical model predictions (`"may coincide"`, `"modeled how"`, `"consistent with"`).
     - Section 2.2: softened `Khadaroo & Seetanah (2010)` (`"consistent with physical logistics complementing trade openness"`) and `Sayek (2009)` (`"argued theoretically and found empirically... coinciding with lower FDI inflows"`).
     - Section 2.4: softened last sentence (`"conditions on contemporaneous output growth and domestic investment, which may move alongside both trade and FDI"`).
     - Section 2.5: softened `Aitken & Harrison (1999)`, `Javorcik (2004)`, and `Alfaro et al. (2004)` mechanisms (`"consistent with"`).
     - Section 5.2: softened Pesaran CD drop (`"consistent with year effects absorbing part of the common cross-country variation"`).
     - Section 5.3: removed `"eliminates the hyperinflation-driven inflation term"`, reporting the winsorised `inflation` estimate directly (`0.0007`, `p = 0.9536`).
     - Section 6.1: softened supply-chain interpretation (`"is consistent with"`, `"may operate as complements"`).
     - Section 6.2 items 2, 3, 5, 6: softened reverse causality (`"may expand"`), cross-country dependence (`"may correlate"`), commodity cycles (`"consistent with"`, `"may move"`), and GDP denominator sensitivity (`"may move these ratios together"`).

4. **Policy section (Section 7) and conclusion:**
   - Removed recommendations on customs procedures, border bottlenecks, and transparent trade rules (untested).
   - Removed the level claim that open economies `"consistently recorded higher FDI inflows relative to GDP."`
   - Replaced with two bounded implications following directly from within-country co-movement (`trade` and `gcf`), stating the limits of observational fixed-effects inference while retaining cautions on lagged trade (`24.6%` attenuation), cross-sectional dependence, and resource-exporting outliers (`COG`).

5. **Literature and sourcing:**
   - **Section 3.1:** Replaced `IMF (2023) and UNCTAD (2023)` for the FDI definition with `International Monetary Fund (2009)` (*Balance of Payments and International Investment Position Manual*, 6th ed., BPM6, `https://doi.org/10.5089/9781589068124.069`) and `OECD (2008)` (*OECD Benchmark Definition of Foreign Direct Investment*, 4th ed., `https://doi.org/10.1787/9789264045743-en`).
   - **IMF World Economic Outlook (October 2023):** Verified via `imf.org` and OpenAlex/Crossref that `10.5089/9798400235801.081` is the official DOI for *World Economic Outlook, October 2023: Navigating Global Divergences* (ISBN `979-8-40023-580-1`); removed the entry and its Section 1 citation in `v2` so IMF is cited via `International Monetary Fund (2009)` (BPM6) and total references remain at 60.
   - **Marques & Caetano (2020):** Removed from Section 2.6 and the `v2` reference list because the article examines CO2 emission-reduction targets; replaced with verified FDI-determinants study **Maryam & Mittal (2020)** (*Foreign direct investment into BRICS: an empirical analysis*, *Transnational Corporations Review*, 12(1), 1–9, `https://doi.org/10.1080/19186444.2019.1709400`).
   - **Saha, Sadekin, & Saha (2022):** Verified against the published abstract (`10.1016/j.heliyon.2022.e10828`). Removed the unverified claim about trade openness and fixed effects; reworded strictly to what the paper reports (two-step system GMM and threshold analysis across 28 lower-middle-income countries over 2002–2018: control of corruption and regulatory quality positively associated with FDI, regulatory quality positive above log per-capita GDP threshold `7.197`, rule of law and voice/accountability negative, government effectiveness and political stability insignificant).

## UNRESOLVED

- **Number audit against `outputs/tables/`:** None. All estimates, standard errors, p-values, sample counts (`N`), country counts, diagnostic statistics, winsorisation cut-offs, spot-check counts, and derived percentages (`34.7%` Pesaran CD difference, `24.6%` lagged-trade attenuation, `10.4%` of mean FDI, `0.0058` max LOO shift) match the CSV files in `outputs/tables/` and `docs/decisions.md` (`D01`–`D14`). (Note: in Section 5.1, the winsorised inflation p-value `0.9536` from `h1_robust_winsor.csv` is printed rounded to two decimals as `p = 0.95` per Fix 3's exact phrasing, while `0.9536` is retained in Section 5.3.)
