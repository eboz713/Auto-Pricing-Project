suppressPackageStartupMessages(library(dplyr))

poisson_dev <- function(y, mu) {
  2 * sum(ifelse(y == 0, mu, y * log(y / mu) - (y - mu)))
}

dev_per_policy <- function(m, df) {
  poisson_dev(df$ClaimNb, predict(m, newdata = df, type = "response")) / nrow(df)
}

gamma_dev <- function(y, mu, w) {
  2 * sum(w * ((y - mu) / mu - log(y / mu)))
}

freq_by <- function(df, var) {
  df %>%
    group_by(.data[[var]]) %>%
    summarise(exposure  = sum(Exposure),
              claims    = sum(ClaimNb),
              frequency = claims / exposure,
              .groups = "drop")
}

set_base <- function(df, var) {
  df[[var]] <- factor(df[[var]])
  e <- tapply(df$Exposure, df[[var]], sum)
  df[[var]] <- relevel(df[[var]], ref = names(which.max(e)))
  df
}

factor_vars <- c("DrivAgeBand", "VehAgeBand", "BonusBand", "BonusBand2", "VehPower_f",
                 "VehPowerBand", "VehBrand", "BrandGrp", "VehGas", "Area", "Region")

add_features <- function(df) {
  df %>%
    mutate(
      DrivAgeBand  = cut(DrivAge, breaks = c(17, 20, 25, 30, 35, 40, 50, 60, 70, Inf)),
      VehAgeBand   = cut(VehAge, breaks = c(-1, 0, 2, 5, 10, 15, Inf)),
      BonusBand    = cut(BonusMalus, breaks = c(49, 50, 60, 70, 80, 100, Inf)),
      BonusBand2   = cut(BonusMalus, breaks = c(49, 50, 60, 80, 100, Inf)),
      VehPower_f   = factor(pmin(VehPower, 12)),
      VehPowerBand = cut(VehPower, breaks = c(-Inf, 5, 7, 8, Inf)),
      BrandGrp     = factor(ifelse(VehBrand %in% c("B11", "B12"), "B11_B12", "Other")),
      VehNew       = as.integer(VehAge == 0),
      HighBM       = as.integer(BonusMalus > 100),
      logDensity   = log(Density)
    )
}

annual_data <- function(df) {
  df$Exposure <- 1
  df
}

load_sets <- function(path = "data/model_sets.rds") {
  readRDS(path)
}

read_claims <- function(db = "data/freMTPL2.sqlite") {
  con <- DBI::dbConnect(RSQLite::SQLite(), db)
  out <- DBI::dbGetQuery(con, "SELECT IDpol, ClaimAmount FROM sev_raw")
  DBI::dbDisconnect(con)
  out
}
