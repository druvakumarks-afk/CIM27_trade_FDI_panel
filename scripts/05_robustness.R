set.seed(2026)

suppressPackageStartupMessages({
  library(plm)
  library(lmtest)
  library(sandwich)
})

dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)

raw_df <- read.csv("data/clean/panel_analysis.csv", stringsAsFactors = FALSE)
raw_df <- raw_df[order(raw_df$iso3, raw_df$year), ]

# Create exact calendar-year t-1 lagged trade before complete-case filtering
lag_lookup <- raw_df[, c("iso3", "year", "trade")]
lag_lookup$year <- lag_lookup$year + 1L
names(lag_lookup)[3] <- "trade_lag1"
raw_df <- merge(raw_df, lag_lookup, by = c("iso3", "year"), all.x = TRUE, sort = FALSE)
raw_df <- raw_df[order(raw_df$iso3, raw_df$year), ]

vars_main <- c("iso3", "year", "fdi", "trade", "gdp_pc_growth", "inflation", "gcf")
vars_lag  <- c("iso3", "year", "fdi", "trade_lag1", "gdp_pc_growth", "inflation", "gcf")

cc_main <- raw_df[complete.cases(raw_df[, vars_main]), ]
pdata_main <- pdata.frame(cc_main, index = c("iso3", "year"), drop.index = FALSE)

fml_main <- fdi ~ trade + gdp_pc_growth + inflation + gcf
fml_lag  <- fdi ~ trade_lag1 + gdp_pc_growth + inflation + gcf

# Baseline Country + Year FE (for LOO shift comparison)
mod_base <- plm(fml_main, data = pdata_main, model = "within", effect = "twoways")
base_trade_est <- unname(coef(mod_base)["trade"])

# (a) Driscoll-Kraay standard errors on Country + Year FE
vc_dk <- vcovSCC(mod_base, type = "HC1")
ct_dk <- coeftest(mod_base, vcov. = vc_dk)
row_a <- data.frame(
  check = "(a) Driscoll-Kraay SE (Country + Year FE)",
  estimate = as.numeric(ct_dk["trade", "Estimate"]),
  std_error = as.numeric(ct_dk["trade", "Std. Error"]),
  p_value = as.numeric(ct_dk["trade", 4]),
  N = as.integer(nobs(mod_base)),
  countries = as.integer(pdim(mod_base)$nT$n),
  stringsAsFactors = FALSE
)

# (b) Lagged trade (t-1), Country + Year FE, clustered by country
cc_lag <- raw_df[complete.cases(raw_df[, vars_lag]), ]
pdata_lag <- pdata.frame(cc_lag, index = c("iso3", "year"), drop.index = FALSE)
mod_lag <- plm(fml_lag, data = pdata_lag, model = "within", effect = "twoways")
vc_lag <- vcovHC(mod_lag, method = "arellano", type = "HC1", cluster = "group")
ct_lag <- coeftest(mod_lag, vcov. = vc_lag)
row_b <- data.frame(
  check = "(b) Lagged trade t-1 (Country + Year FE)",
  estimate = as.numeric(ct_lag["trade_lag1", "Estimate"]),
  std_error = as.numeric(ct_lag["trade_lag1", "Std. Error"]),
  p_value = as.numeric(ct_lag["trade_lag1", 4]),
  N = as.integer(nobs(mod_lag)),
  countries = as.integer(pdim(mod_lag)$nT$n),
  stringsAsFactors = FALSE
)

# (c) Exclude years 2008, 2009, 2020, Country + Year FE, clustered by country
cc_nocrisis <- cc_main[!(cc_main$year %in% c(2008, 2009, 2020)), ]
pdata_nocrisis <- pdata.frame(cc_nocrisis, index = c("iso3", "year"), drop.index = FALSE)
mod_nocrisis <- plm(fml_main, data = pdata_nocrisis, model = "within", effect = "twoways")
vc_nocrisis <- vcovHC(mod_nocrisis, method = "arellano", type = "HC1", cluster = "group")
ct_nocrisis <- coeftest(mod_nocrisis, vcov. = vc_nocrisis)
row_c <- data.frame(
  check = "(c) Excl. 2008, 2009, 2020 (Country + Year FE)",
  estimate = as.numeric(ct_nocrisis["trade", "Estimate"]),
  std_error = as.numeric(ct_nocrisis["trade", "Std. Error"]),
  p_value = as.numeric(ct_nocrisis["trade", 4]),
  N = as.integer(nobs(mod_nocrisis)),
  countries = as.integer(pdim(mod_nocrisis)$nT$n),
  stringsAsFactors = FALSE
)

# (d) Leave-one-country-out across all 93 estimation-sample countries
sample_isos <- sort(unique(cc_main$iso3))
stopifnot(length(sample_isos) == 93L)

loo_list <- vector("list", length(sample_isos))
loo_n <- integer(length(sample_isos))
for (i in seq_along(sample_isos)) {
  iso <- sample_isos[i]
  sub_df <- cc_main[cc_main$iso3 != iso, ]
  sub_pdata <- pdata.frame(sub_df, index = c("iso3", "year"), drop.index = FALSE)
  mod_loo <- plm(fml_main, data = sub_pdata, model = "within", effect = "twoways")
  vc_loo <- vcovHC(mod_loo, method = "arellano", type = "HC1", cluster = "group")
  ct_loo <- coeftest(mod_loo, vcov. = vc_loo)
  loo_n[i] <- as.integer(nobs(mod_loo))
  loo_list[[i]] <- data.frame(
    dropped_iso3 = iso,
    estimate = as.numeric(ct_loo["trade", "Estimate"]),
    std_error = as.numeric(ct_loo["trade", "Std. Error"]),
    p_value = as.numeric(ct_loo["trade", 4]),
    stringsAsFactors = FALSE
  )
}
loo_df <- do.call(rbind, loo_list)
write.csv(loo_df, "outputs/tables/h1_leave_one_out.csv", row.names = FALSE)

abs_shift <- abs(loo_df$estimate - base_trade_est)
idx_max_shift <- which.max(abs_shift)
idx_min_est <- which.min(loo_df$estimate)
idx_max_est <- which.max(loo_df$estimate)

row_d <- data.frame(
  check = sprintf("(d) Leave-one-out (max shift: drop %s)", loo_df$dropped_iso3[idx_max_shift]),
  estimate = loo_df$estimate[idx_max_shift],
  std_error = loo_df$std_error[idx_max_shift],
  p_value = loo_df$p_value[idx_max_shift],
  N = loo_n[idx_max_shift],
  countries = 92L,
  stringsAsFactors = FALSE
)

robust_checks <- rbind(row_a, row_b, row_c, row_d)
write.csv(robust_checks, "outputs/tables/h1_robust_checks.csv", row.names = FALSE)

cat("=== h1_robust_checks.csv ===\n")
print(robust_checks)
cat(sprintf("\nBaseline Country + Year FE trade estimate: %.8f\n", base_trade_est))
cat(sprintf("LOO min estimate: %.8f (dropped: %s, p=%.6e)\n",
            loo_df$estimate[idx_min_est], loo_df$dropped_iso3[idx_min_est], loo_df$p_value[idx_min_est]))
cat(sprintf("LOO max estimate: %.8f (dropped: %s, p=%.6e)\n",
            loo_df$estimate[idx_max_est], loo_df$dropped_iso3[idx_max_est], loo_df$p_value[idx_max_est]))
cat(sprintf("LOO largest abs change from baseline: %.8f (dropped: %s, est=%.8f, p=%.6e)\n",
            abs_shift[idx_max_shift], loo_df$dropped_iso3[idx_max_shift],
            loo_df$estimate[idx_max_shift], loo_df$p_value[idx_max_shift]))
cat(sprintf("All LOO positive: %s | Max LOO p-value: %.6e\n",
            all(loo_df$estimate > 0), max(loo_df$p_value)))
