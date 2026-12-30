set.seed(2026)

suppressPackageStartupMessages({
  library(plm)
  library(lmtest)
  library(sandwich)
})

# Load panel_analysis.csv without modifying it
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
cc_lag  <- raw_df[complete.cases(raw_df[, vars_lag]), ]

pdata_main <- pdata.frame(cc_main, index = c("iso3", "year"), drop.index = FALSE)
fml <- fdi ~ trade + gdp_pc_growth + inflation + gcf

mod_twfe <- plm(fml, data = pdata_main, model = "within", effect = "twoways")

# Task 1: Inspect panel dimensions, time gaps, clustered SE, and Driscoll-Kraay SE across maxlag and type
pd <- pdim(mod_twfe)
cat("=== Panel dimensions (mod_twfe) ===\n")
cat(sprintf("Balanced: %s | n=%d | T=%d | N=%d | Ti range=[%d, %d]\n",
            pd$balanced, pd$nT$n, pd$nT$T, pd$nT$N, min(pd$Tint$Ti), max(pd$Tint$Ti)))
cat(sprintf("Default vcovSCC maxlag = floor(max(Ti)^(1/4)) = floor(%d^(1/4)) = %d\n",
            max(pd$Tint$Ti), floor(max(pd$Tint$Ti)^(1/4))))

# Check internal time gaps in cc_main
gap_counts <- tapply(cc_main$year, cc_main$iso3, function(y) sum(diff(sort(y)) > 1))
cat(sprintf("Countries with internal year gaps in cc_main: %d (total gap jumps: %d)\n",
            sum(gap_counts > 0), sum(gap_counts)))

se_cluster_hc1 <- sqrt(vcovHC(mod_twfe, method = "arellano", type = "HC1", cluster = "group")["trade", "trade"])
se_cluster_hc0 <- sqrt(vcovHC(mod_twfe, method = "arellano", type = "HC0", cluster = "group")["trade", "trade"])
se_cluster_sss <- sqrt(vcovHC(mod_twfe, method = "arellano", type = "sss", cluster = "group")["trade", "trade"])
cat(sprintf("\nCountry-clustered SEs: HC1=%.8f | HC0=%.8f | sss=%.8f\n",
            se_cluster_hc1, se_cluster_hc0, se_cluster_sss))

cat("\nDriscoll-Kraay SEs (vcovSCC) across maxlag and type:\n")
for (ml in c(0, 1, 2, 3, 4, 5, 6, 8, 10, 15)) {
  se_hc0 <- sqrt(vcovSCC(mod_twfe, type = "HC0", maxlag = ml)["trade", "trade"])
  se_hc1 <- sqrt(vcovSCC(mod_twfe, type = "HC1", maxlag = ml)["trade", "trade"])
  se_sss <- sqrt(vcovSCC(mod_twfe, type = "sss", maxlag = ml)["trade", "trade"])
  cat(sprintf("  maxlag=%2d | HC0=%.8f | HC1=%.8f | sss=%.8f\n", ml, se_hc0, se_hc1, se_sss))
}

# Check on strictly balanced subset (Ti == 19)
full_isos <- names(pd$Tint$Ti)[pd$Tint$Ti == 19]
cc_bal <- cc_main[cc_main$iso3 %in% full_isos, ]
pdata_bal <- pdata.frame(cc_bal, index = c("iso3", "year"), drop.index = FALSE)
mod_bal <- plm(fml, data = pdata_bal, model = "within", effect = "twoways")
se_bal_cl <- sqrt(vcovHC(mod_bal, method = "arellano", type = "HC1", cluster = "group")["trade", "trade"])
se_bal_dk2 <- sqrt(vcovSCC(mod_bal, type = "HC1", maxlag = 2)["trade", "trade"])
se_bal_dk4 <- sqrt(vcovSCC(mod_bal, type = "HC1", maxlag = 4)["trade", "trade"])
cat(sprintf("\nStrictly balanced subset (n=%d, T=19, N=%d): Clustered HC1=%.8f | DK maxlag=2 HC1=%.8f | DK maxlag=4 HC1=%.8f\n",
            length(full_isos), nrow(cc_bal), se_bal_cl, se_bal_dk2, se_bal_dk4))

# Task 2: Exact lag sample check by country
cc_main$key <- paste(cc_main$iso3, cc_main$year, sep = "_")
cc_lag$key  <- paste(cc_lag$iso3, cc_lag$year, sep = "_")

isos <- sort(unique(cc_main$iso3))
lag_rows <- vector("list", length(isos))
for (i in seq_along(isos)) {
  iso <- isos[i]
  sub_m <- cc_main[cc_main$iso3 == iso, ]
  sub_l <- cc_lag[cc_lag$iso3 == iso, ]
  dropped <- sub_m[!(sub_m$key %in% sub_l$key), ]
  lag_rows[[i]] <- data.frame(
    iso3 = iso,
    country = sub_m$country[1],
    rows_main = nrow(sub_m),
    rows_lag = nrow(sub_l),
    rows_dropped = nrow(dropped),
    dropped_years = if (nrow(dropped) > 0) paste(sort(dropped$year), collapse = ";") else "",
    stringsAsFactors = FALSE
  )
}
lag_check_df <- do.call(rbind, lag_rows)
lag_check_df <- lag_check_df[order(-lag_check_df$rows_dropped, lag_check_df$iso3), ]
write.csv(lag_check_df, "outputs/tables/h1_lag_sample_check.csv", row.names = FALSE)

cat(sprintf("\nTask 2 Lag sample check: sum(rows_main)=%d, sum(rows_lag)=%d, sum(rows_dropped)=%d across %d countries\n",
            sum(lag_check_df$rows_main), sum(lag_check_df$rows_lag), sum(lag_check_df$rows_dropped), nrow(lag_check_df)))
cat("Countries with rows_dropped != 1:\n")
print(lag_check_df[lag_check_df$rows_dropped != 1, ])

# Task 3: Relabel h1_leave_one_out.csv without rerunning models
loo <- read.csv("outputs/tables/h1_leave_one_out.csv", stringsAsFactors = FALSE)
loo$stat_type <- "p-value for the estimate of that run."
write.csv(loo, "outputs/tables/h1_leave_one_out.csv", row.names = FALSE)
cat(sprintf("\nTask 3 Relabelled outputs/tables/h1_leave_one_out.csv (%d rows, columns: %s)\n",
            nrow(loo), paste(names(loo), collapse = ", ")))
