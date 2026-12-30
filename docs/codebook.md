# Codebook — `panel_main.csv`

- **Dataset file:** `data/clean/panel_main.csv`
- **Structure:** Balanced country-year panel (one row per economy-year)
- **Sample:** 106 World Bank lower-middle-income (`LMC`, 47) and upper-middle-income (`UMC`, 59) economies, excluding aggregates, over 2005–2023 (19 years, 2,014 rows)
- **Missing value encoding:** `NA` (no imputation or estimation applied)
- **Coverage note:** The 2005–2023 coverage claim (19/19 years) applies to each WDI series across the whole sample, not to each individual country-year; individual economies may have partial coverage or zero observations for specific indicators (e.g., 9 economies have no `trade` observations and 10 economies have no `gcf` observations in 2005–2023).
- **Download date:** 2026-12-23

## Variables

| Variable | Description | WDI Code | Units | Source | Missing Count (%) |
| --- | --- | --- | --- | --- | --- |
| `iso3` | 3-letter ISO country/economy code | N/A (WDI Country Metadata `id`) | Text (ISO-3166 alpha-3 / WB code) | World Bank WDI Country Metadata | 0 (0.00%) |
| `country` | Economy name | N/A (WDI Country Metadata `name`) | Text | World Bank WDI Country Metadata | 0 (0.00%) |
| `year` | Calendar year | N/A (WDI `date`, 2005–2023) | Year (integer) | World Bank WDI | 0 (0.00%) |
| `trade` | Trade (% of GDP) — sum of exports and imports of goods and services as a share of GDP | `NE.TRD.GNFS.ZS` | % of GDP | World Bank World Development Indicators (Country official statistics, National Statistical Organizations and/or Central Banks; OECD National Accounts; World Bank staff estimates) | 257 (12.76%) |
| `fdi` | Foreign direct investment, net inflows (% of GDP) | `BX.KLT.DINV.WD.GD.ZS` | % of GDP | World Bank World Development Indicators (IMF International Financial Statistics and Balance of Payments databases; World Bank International Debt Statistics; World Bank and OECD GDP estimates) | 37 (1.84%) |
| `gdp_pc_growth` | GDP per capita growth (annual %) | `NY.GDP.PCAP.KD.ZG` | Annual % | World Bank World Development Indicators (Country official statistics, National Statistical Organizations and/or Central Banks; OECD National Accounts; World Bank staff estimates) | 13 (0.65%) |
| `inflation` | Inflation, consumer prices (annual %) | `FP.CPI.TOTL.ZG` | Annual % | World Bank World Development Indicators (IMF International Financial Statistics database) | 130 (6.45%) |
| `gcf` | Gross capital formation (% of GDP) | `NE.GDI.TOTL.ZS` | % of GDP | World Bank World Development Indicators (Country official statistics, National Statistical Organizations and/or Central Banks; OECD National Accounts; World Bank staff estimates) | 302 (15.00%) |
