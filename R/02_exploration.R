library(DBI)
library(RSQLite)
library(dplyr)
library(ggplot2)
source("R/helpers.R")

con <- dbConnect(SQLite(), "data/freMTPL2.sqlite")
model_data <- dbGetQuery(con, "SELECT * FROM model_data")
dbDisconnect(con)

model_data <- add_features(model_data)

explore_vars <- c("Area", "VehBrand", "VehGas", "Region",
                  "DrivAgeBand", "VehAgeBand", "BonusBand", "VehPower_f")

dir.create("report/figures", recursive = TRUE, showWarnings = FALSE)

tables <- lapply(explore_vars, function(v) freq_by(model_data, v))
names(tables) <- explore_vars

for (v in explore_vars) {
  cat("\n==", v, "==\n")
  print(as.data.frame(tables[[v]]))
  write.csv(tables[[v]], file.path("report", paste0("exploration_", v, ".csv")), row.names = FALSE)
}

plot_freq <- function(df, var_name) {
  tbl <- df %>%
    group_by(.data[[var_name]]) %>%
    summarise(frequency = sum(ClaimNb) / sum(Exposure), .groups = "drop")
  ggplot(tbl, aes(x = .data[[var_name]], y = frequency)) +
    geom_col() +
    labs(title = paste("Claim frequency by", var_name), y = "Claims per policy-year") +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
}

for (v in explore_vars) {
  ggsave(file.path("report/figures", paste0("freq_", v, ".png")),
         plot_freq(model_data, v), width = 7, height = 4)
}

sev_raw <- read_claims()
print(quantile(sev_raw$ClaimAmount, c(0.5, 0.9, 0.99, 0.995, 0.999, 1)))

p_sev <- ggplot(sev_raw, aes(ClaimAmount)) +
  geom_histogram(bins = 60) +
  scale_x_log10() +
  labs(title = "Distribution of claim amounts (log scale)", x = "Claim amount", y = "Number of claims")
ggsave("report/figures/severity_distribution.png", p_sev, width = 7, height = 4)
