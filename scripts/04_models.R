set.seed(2026)

suppressPackageStartupMessages({
  library(plm)
  library(lmtest)
  library(sandwich)
  library(car)
})

dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)

vars_needed <- c("iso3", "year", "fdi", "trade", "gdp_pc_growth", "inflation", "gcf")
fml <- fdi ~ trade + gdp_pc_growth + inflation + gcf

extract_model_rows <- function(model_name, fit_expr, eval_env = parent.frame()) {
  tryCatch({
    mod <- eval(fit_expr, envir = eval_env)
    vc <- vcovHC(mod, method = "arellano", type = "HC1", cluster = "group")
    ct <- coeftest(mod, vcov. = vc)
    sm <- summary(mod)
    rsq <- unname(as.numeric(sm$r.squared["rsq"]))
    adj_rsq <- unname(as.numeric(sm$r.squared["adjrsq"]))
    n_obs <- as.integer(nobs(mod))
    n_countries <- as.integer(pdim(mod)$nT$n)

    data.frame(
      model = model_name,
      term = rownames(ct),
      estimate = as.numeric(ct[, "Estimate"]),
      std_error = as.numeric(ct[, "Std. Error"]),
      statistic = as.numeric(ct[, 3]),
      p_value = as.numeric(ct[, 4]),
      N = n_obs,
      countries = n_countries,
      r_squared = rsq,
      adj_r_squared = adj_rsq,
      status = "OK",
      error_message = "",
      stringsAsFactors = FALSE
    )
  }, error = function(e) {
    data.frame(
      model = model_name,
      term = NA_character_,
      estimate = NA_real_,
      std_error = NA_real_,
      statistic = NA_real_,
      p_value = NA_real_,
      N = NA_integer_,
      countries = NA_integer_,
      r_squared = NA_real_,
      adj_r_squared = NA_real_,
      status = "FAILED",
      error_message = conditionMessage(e),
      stringsAsFactors = FALSE
    )
  })
}

run_suite <- function(df_path) {
  raw_df <- read.csv(df_path, stringsAsFactors = FALSE)
  cc_df <- raw_df[complete.cases(raw_df[, vars_needed]), ]
  cc_df <- cc_df[order(cc_df$iso3, cc_df$year), ]
  pdata <- pdata.frame(cc_df, index = c("iso3", "year"), drop.index = FALSE)

  m_pool <- extract_model_rows("Pooled OLS", quote(plm(fml, data = pdata, model = "pooling")))
  m_fe   <- extract_model_rows("Country FE", quote(plm(fml, data = pdata, model = "within", effect = "individual")))
  m_re   <- extract_model_rows("Random Effects", quote(plm(fml, data = pdata, model = "random", effect = "individual")))
  m_twfe <- extract_model_rows("Country + Year FE", quote(plm(fml, data = pdata, model = "within", effect = "twoways")))

  res <- rbind(m_pool, m_fe, m_re, m_twfe)
  list(table = res, pdata = pdata, cc_df = cc_df)
}

# 1. Main specification on panel_analysis.csv
main_run <- run_suite("data/clean/panel_analysis.csv")
write.csv(main_run$table, "outputs/tables/h1_fdi_models.csv", row.names = FALSE)

# 2. Robustness: winsorised panel
winsor_run <- run_suite("data/clean/panel_analysis_winsor.csv")
write.csv(winsor_run$table, "outputs/tables/h1_robust_winsor.csv", row.names = FALSE)

# 3. Robustness: first differences on main sample
fd_table <- extract_model_rows(
  "First Differences",
  quote(plm(fml, data = main_run$pdata, model = "fd"))
)
write.csv(fd_table, "outputs/tables/h1_first_diff.csv", row.names = FALSE)

# 4. Diagnostics on main sample
diag_rows <- list()

add_diag <- function(test_name, detail, expr) {
  row <- tryCatch({
    ht <- eval(expr)
    data.frame(
      test = test_name,
      detail = detail,
      statistic = unname(as.numeric(ht$statistic)),
      df = if (is.null(ht$parameter)) NA_character_ else paste(names(ht$parameter), unname(ht$parameter), sep = "=", collapse = "; "),
      p_value = unname(as.numeric(ht$p.value)),
      value = NA_real_,
      status = "OK",
      error_message = "",
      stringsAsFactors = FALSE
    )
  }, error = function(e) {
    data.frame(
      test = test_name,
      detail = detail,
      statistic = NA_real_,
      df = NA_character_,
      p_value = NA_real_,
      value = NA_real_,
      status = "FAILED",
      error_message = conditionMessage(e),
      stringsAsFactors = FALSE
    )
  })
  diag_rows[[length(diag_rows) + 1]] <<- row
}

mod_fe <- plm(fml, data = main_run$pdata, model = "within", effect = "individual")
mod_re <- plm(fml, data = main_run$pdata, model = "random", effect = "individual")
mod_twfe <- plm(fml, data = main_run$pdata, model = "within", effect = "twoways")

add_diag("Hausman (FE vs RE)", "phtest(Country FE, Random Effects)", quote(phtest(mod_fe, mod_re)))
add_diag("Wooldridge serial correlation (FE)", "pwartest(Country FE)", quote(pwartest(mod_fe)))
add_diag("Pesaran CD (Country FE)", "pcdtest(Country FE, test='cd')", quote(pcdtest(mod_fe, test = "cd")))
add_diag("Pesaran CD (Country + Year FE)", "pcdtest(Country + Year FE, test='cd')", quote(pcdtest(mod_twfe, test = "cd")))

# VIF on pooled complete-case OLS
tryCatch({
  lm_pool <- lm(fml, data = main_run$cc_df)
  vifs <- car::vif(lm_pool)
  for (nm in names(vifs)) {
    diag_rows[[length(diag_rows) + 1]] <- data.frame(
      test = "VIF",
      detail = nm,
      statistic = NA_real_,
      df = NA_character_,
      p_value = NA_real_,
      value = unname(as.numeric(vifs[nm])),
      status = "OK",
      error_message = "",
      stringsAsFactors = FALSE
    )
  }
}, error = function(e) {
  diag_rows[[length(diag_rows) + 1]] <<- data.frame(
    test = "VIF",
    detail = "car::vif(lm_pool)",
    statistic = NA_real_,
    df = NA_character_,
    p_value = NA_real_,
    value = NA_real_,
    status = "FAILED",
    error_message = conditionMessage(e),
    stringsAsFactors = FALSE
  )
})

diag_df <- do.call(rbind, diag_rows)
write.csv(diag_df, "outputs/tables/h1_diagnostics.csv", row.names = FALSE)

cat("=== Main Models (h1_fdi_models.csv) ===\n")
print(main_run$table)
cat("\n=== Winsorised Models (h1_robust_winsor.csv) ===\n")
print(winsor_run$table)
cat("\n=== First Differences (h1_first_diff.csv) ===\n")
print(fd_table)
cat("\n=== Diagnostics (h1_diagnostics.csv) ===\n")
print(diag_df)
