set.seed(2026)

suppressPackageStartupMessages({
  library(ggplot2)
})

dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/figures", recursive = TRUE, showWarnings = FALSE)

# Load panel files (read-only)
panel_main <- read.csv("data/clean/panel_main.csv", stringsAsFactors = FALSE)
panel_an   <- read.csv("data/clean/panel_analysis.csv", stringsAsFactors = FALSE)

vars <- c("fdi", "trade", "gdp_pc_growth", "inflation", "gcf")
vars_req <- c("iso3", "year", vars)
cc <- panel_an[complete.cases(panel_an[, vars_req]), ]
cc <- cc[order(cc$iso3, cc$year), ]

# ------------------------------------------------------------------------------
# Table 1: Descriptive statistics (panel_analysis.csv & complete-case sample)
# ------------------------------------------------------------------------------
calc_desc <- function(df, sample_label) {
  rows <- lapply(vars, function(v) {
    x <- df[[v]]
    x <- x[!is.na(x)]
    data.frame(
      sample = sample_label,
      variable = v,
      N = length(x),
      mean = mean(x),
      sd = sd(x),
      min = min(x),
      max = max(x),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

desc_df <- rbind(
  calc_desc(panel_an, "Analysis sample (97 economies, all non-missing)"),
  calc_desc(cc, "Complete-case sample (93 economies, N=1608)")
)
write.csv(desc_df, "outputs/tables/descriptives.csv", row.names = FALSE)

# ------------------------------------------------------------------------------
# Table 2, Table 3, Table 4 formatted CSV exports from existing model outputs
# ------------------------------------------------------------------------------
m_main <- read.csv("outputs/tables/h1_fdi_models.csv", stringsAsFactors = FALSE)
m_fd   <- read.csv("outputs/tables/h1_first_diff.csv", stringsAsFactors = FALSE)
t2     <- rbind(m_main, m_fd)
write.csv(t2, "outputs/tables/table2_main_estimates.csv", row.names = FALSE)

t3 <- read.csv("outputs/tables/h1_diagnostics.csv", stringsAsFactors = FALSE)
write.csv(t3, "outputs/tables/table3_diagnostics.csv", row.names = FALSE)

m_rc <- read.csv("outputs/tables/h1_robust_checks.csv", stringsAsFactors = FALSE)
m_wi <- read.csv("outputs/tables/h1_robust_winsor.csv", stringsAsFactors = FALSE)
m_wi_trade <- m_wi[m_wi$term == "trade", ]
t4 <- rbind(
  data.frame(
    source = "h1_robust_checks.csv",
    specification = m_rc$check,
    estimate = m_rc$estimate,
    std_error = m_rc$std_error,
    p_value = m_rc$p_value,
    N = m_rc$N,
    countries = m_rc$countries,
    stringsAsFactors = FALSE
  ),
  data.frame(
    source = "h1_robust_winsor.csv",
    specification = paste("Winsorised (1%/99%):", m_wi_trade$model),
    estimate = m_wi_trade$estimate,
    std_error = m_wi_trade$std_error,
    p_value = m_wi_trade$p_value,
    N = m_wi_trade$N,
    countries = m_wi_trade$countries,
    stringsAsFactors = FALSE
  )
)
write.csv(t4, "outputs/tables/table4_robustness.csv", row.names = FALSE)

# ------------------------------------------------------------------------------
# Table 5 (Appendix): Sample composition
# ------------------------------------------------------------------------------
isos_main <- sort(unique(panel_main$iso3))
isos_an   <- sort(unique(panel_an$iso3))
isos_cc   <- sort(unique(cc$iso3))

excl_no_trade <- setdiff(isos_main, isos_an)
excl_cc       <- setdiff(isos_an, isos_cc)

name_map <- setNames(panel_main$country[!duplicated(panel_main$iso3)],
                     panel_main$iso3[!duplicated(panel_main$iso3)])

fmt_list <- function(isos) {
  paste(sprintf("%s (%s)", name_map[isos], isos), collapse = "; ")
}

t5 <- data.frame(
  stage = c(
    "WDI middle-income sample (LMC + UMC, excl. aggregates)",
    "Excluded: zero trade observations 2005-2023 (D06)",
    "Analysis sample (panel_analysis.csv)",
    "Excluded: zero complete-case rows (missing all inflation or gcf)",
    "Complete-case estimation sample (Pooled, FE, RE, TWFE, Winsorised)",
    "First-differences sample (h1_first_diff.csv)",
    "Lagged-trade (t-1) sample (h1_robust_checks.csv)"
  ),
  economies = c(
    length(isos_main),
    length(excl_no_trade),
    length(isos_an),
    length(excl_cc),
    length(isos_cc),
    93L,
    93L
  ),
  country_year_rows = c(
    nrow(panel_main),
    sum(panel_main$iso3 %in% excl_no_trade),
    nrow(panel_an),
    sum(panel_an$iso3 %in% excl_cc),
    nrow(cc),
    m_fd$N[1],
    m_rc$N[2]
  ),
  economies_list = c(
    "47 Lower-Middle-Income + 59 Upper-Middle-Income economies",
    fmt_list(excl_no_trade),
    "97 middle-income economies with >=1 year of trade data",
    fmt_list(excl_cc),
    "93 middle-income economies with complete observations on all 5 model variables",
    "Same 93 economies after annual first differencing",
    "Same 93 economies with non-missing trade in year t-1"
  ),
  stringsAsFactors = FALSE
)
write.csv(t5, "outputs/tables/table5_sample_composition.csv", row.names = FALSE)

# ------------------------------------------------------------------------------
# Annual means table for Figure 2 (complete-case sample and analysis sample)
# ------------------------------------------------------------------------------
yrs <- sort(unique(cc$year))
ann_df <- do.call(rbind, lapply(yrs, function(y) {
  sub_cc <- cc[cc$year == y, ]
  sub_an <- panel_an[panel_an$year == y, ]
  data.frame(
    year = y,
    n_cc = nrow(sub_cc),
    mean_trade_cc = mean(sub_cc$trade),
    mean_fdi_cc = mean(sub_cc$fdi),
    n_an_trade = sum(!is.na(sub_an$trade)),
    mean_trade_an = mean(sub_an$trade, na.rm = TRUE),
    n_an_fdi = sum(!is.na(sub_an$fdi)),
    mean_fdi_an = mean(sub_an$fdi, na.rm = TRUE),
    stringsAsFactors = FALSE
  )
}))
write.csv(ann_df, "outputs/tables/annual_means.csv", row.names = FALSE)

# Plain publication theme (black/grey, no decoration)
theme_plain <- theme_bw(base_size = 10) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major = element_line(colour = "grey90", linewidth = 0.3),
    panel.border = element_rect(colour = "black", linewidth = 0.6),
    axis.text = element_text(colour = "black"),
    axis.title = element_text(colour = "black"),
    plot.title = element_text(colour = "black", face = "bold", size = 10.5),
    plot.subtitle = element_text(colour = "grey30", size = 8.5),
    legend.background = element_rect(fill = "white", colour = "grey70", linewidth = 0.3)
  )

save_fig <- function(p, stub, width = 7, height = 4.6) {
  ggsave(sprintf("outputs/figures/%s.png", stub), plot = p, width = width, height = height, dpi = 300)
  ggsave(sprintf("outputs/figures/%s.pdf", stub), plot = p, width = width, height = height)
}

# ------------------------------------------------------------------------------
# Figure 1: Within-country scatter of demeaned trade openness vs demeaned FDI
# ------------------------------------------------------------------------------
cc$trade_dm <- cc$trade - ave(cc$trade, cc$iso3, FUN = mean)
cc$fdi_dm   <- cc$fdi   - ave(cc$fdi,   cc$iso3, FUN = mean)

twfe_slope <- m_main$estimate[m_main$model == "Country + Year FE" & m_main$term == "trade"]
dm_lm <- lm(fdi_dm ~ trade_dm, data = cc)
cat(sprintf("Fig 1 demeaned bivariate slope=%.6f | TWFE slope=%.6f\n",
            coef(dm_lm)["trade_dm"], twfe_slope))

p1 <- ggplot(cc, aes(x = trade_dm, y = fdi_dm)) +
  geom_hline(yintercept = 0, linetype = "dotted", colour = "grey60", linewidth = 0.4) +
  geom_vline(xintercept = 0, linetype = "dotted", colour = "grey60", linewidth = 0.4) +
  geom_point(colour = "grey35", alpha = 0.38, size = 1.2) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = "black", linewidth = 0.85) +
  labs(
    x = "Demeaned trade openness (% of GDP, country mean removed)",
    y = "Demeaned FDI net inflows (% of GDP, country mean removed)"
  ) +
  theme_plain
save_fig(p1, "fig1_within_scatter", width = 6.8, height = 4.6)

# ------------------------------------------------------------------------------
# Figure 2: Mean trade openness and mean FDI inflows by year, 2005-2023
# ------------------------------------------------------------------------------
# Scale FDI to trade axis via linear mapping for clean dual-axis display
trade_min <- floor(min(ann_df$mean_trade_cc) / 5) * 5
trade_max <- ceiling(max(ann_df$mean_trade_cc) / 5) * 5
fdi_min   <- 0
fdi_max   <- ceiling(max(ann_df$mean_fdi_cc))

scale_fdi <- function(x) trade_min + (x - fdi_min) * (trade_max - trade_min) / (fdi_max - fdi_min)
inv_fdi   <- function(y) fdi_min + (y - trade_min) * (fdi_max - fdi_min) / (trade_max - trade_min)

ann_long <- rbind(
  data.frame(year = ann_df$year, series = "Mean trade openness (% of GDP, left axis)",
             y_plot = ann_df$mean_trade_cc, stringsAsFactors = FALSE),
  data.frame(year = ann_df$year, series = "Mean FDI net inflows (% of GDP, right axis)",
             y_plot = scale_fdi(ann_df$mean_fdi_cc), stringsAsFactors = FALSE)
)

p2 <- ggplot(ann_long, aes(x = year, y = y_plot, linetype = series, shape = series, colour = series)) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.9) +
  scale_colour_manual(values = c("Mean trade openness (% of GDP, left axis)" = "black",
                                 "Mean FDI net inflows (% of GDP, right axis)" = "grey45")) +
  scale_linetype_manual(values = c("Mean trade openness (% of GDP, left axis)" = "solid",
                                   "Mean FDI net inflows (% of GDP, right axis)" = "dashed")) +
  scale_shape_manual(values = c("Mean trade openness (% of GDP, left axis)" = 16,
                                "Mean FDI net inflows (% of GDP, right axis)" = 17)) +
  scale_x_continuous(breaks = seq(2005, 2023, by = 2)) +
  scale_y_continuous(
    name = "Mean trade openness (% of GDP)",
    sec.axis = sec_axis(~ inv_fdi(.), name = "Mean FDI net inflows (% of GDP)")
  ) +
  labs(x = "Year", colour = NULL, linetype = NULL, shape = NULL) +
  theme_plain +
  theme(legend.position = "bottom", legend.box = "horizontal")
save_fig(p2, "fig2_annual_means", width = 7.2, height = 4.6)

# ------------------------------------------------------------------------------
# Figure 3: Coefficient plot across h1_fdi_models, h1_robust_winsor, h1_robust_checks
# ------------------------------------------------------------------------------
m_main_tr <- m_main[m_main$term == "trade", ]
m_wi_tr   <- m_wi[m_wi$term == "trade", ]

coef_df <- rbind(
  data.frame(group = "Main sample", label = paste("Main:", m_main_tr$model),
             estimate = m_main_tr$estimate, se = m_main_tr$std_error, stringsAsFactors = FALSE),
  data.frame(group = "Winsorised (1%/99%)", label = paste("Winsor:", m_wi_tr$model),
             estimate = m_wi_tr$estimate, se = m_wi_tr$std_error, stringsAsFactors = FALSE),
  data.frame(group = "Robustness checks", label = m_rc$check,
             estimate = m_rc$estimate, se = m_rc$std_error, stringsAsFactors = FALSE)
)
coef_df$ci_low  <- coef_df$estimate - 1.96 * coef_df$se
coef_df$ci_high <- coef_df$estimate + 1.96 * coef_df$se
coef_df$label   <- factor(coef_df$label, levels = rev(coef_df$label))

p3 <- ggplot(coef_df, aes(x = estimate, y = label, shape = group)) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "grey50", linewidth = 0.5) +
  geom_errorbarh(aes(xmin = ci_low, xmax = ci_high), height = 0.22, colour = "grey30", linewidth = 0.6) +
  geom_point(size = 2.3, colour = "black") +
  scale_shape_manual(values = c("Main sample" = 16, "Winsorised (1%/99%)" = 15, "Robustness checks" = 17)) +
  labs(
    x = "Estimated trade coefficient (95% confidence interval)",
    y = NULL,
    shape = NULL
  ) +
  theme_plain +
  theme(legend.position = "bottom")
save_fig(p3, "fig3_coef_plot", width = 7.4, height = 5.2)

# ------------------------------------------------------------------------------
# Figure 4: Leave-one-country-out dot plot from h1_leave_one_out.csv
# ------------------------------------------------------------------------------
loo <- read.csv("outputs/tables/h1_leave_one_out.csv", stringsAsFactors = FALSE)
loo <- loo[order(loo$estimate), ]
loo$rank <- seq_len(nrow(loo))

extremes <- loo[c(1, nrow(loo)), ]

p4 <- ggplot(loo, aes(x = rank, y = estimate)) +
  geom_hline(yintercept = twfe_slope, linetype = "dashed", colour = "black", linewidth = 0.65) +
  geom_point(colour = "grey35", size = 1.6) +
  geom_point(data = extremes, colour = "black", size = 2.4) +
  geom_text(
    data = extremes,
    aes(label = sprintf("%s (%.4f)", dropped_iso3, estimate)),
    vjust = c(1.6, -1.0),
    hjust = c(0.1, 0.9),
    size = 3.0,
    colour = "black"
  ) +
  annotate("text", x = 5, y = twfe_slope + 0.00035,
           label = sprintf("Baseline Country + Year FE = %.4f", twfe_slope),
           hjust = 0, size = 3.0, colour = "black") +
  scale_y_continuous(limits = c(min(loo$estimate) - 0.0015, max(loo$estimate) + 0.0015)) +
  labs(
    x = "Dropped economy (ordered by resulting trade coefficient, 1 to 93)",
    y = "Trade coefficient estimate (Country + Year FE)"
  ) +
  theme_plain
save_fig(p4, "fig4_leave_one_out", width = 7.2, height = 4.6)

cat("Generated all tables and figures successfully.\n")
