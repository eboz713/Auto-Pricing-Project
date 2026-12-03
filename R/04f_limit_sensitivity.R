library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

sev_raw  <- read_claims()
cl_train <- sev_raw[sev_raw$IDpol %in% train$IDpol, ]

test$freq_annual <- predict(glm_freq5, newdata = annual_data(test), type = "response")

lims <- c(100000, 250000, 1e6, Inf)
sev_by_lim <- sapply(lims, function(L) sum(pmin(cl_train$ClaimAmount, L)) / sum(train$ClaimNb))

print(data.frame(
  limit                  = lims,
  sev_per_reported       = round(sev_by_lim, 1),
  ratio_to_250k          = round(sev_by_lim / sev_by_lim[lims == 250000], 3),
  mean_full_year_premium = round(mean(test$freq_annual) * sev_by_lim, 2)
))
