library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

sev_raw  <- read_claims()
cl_train <- sev_raw[sev_raw$IDpol %in% train$IDpol, ]

lim <- 250000
sev_per_reported <- sum(pmin(cl_train$ClaimAmount, lim)) / sum(train$ClaimNb)

test$freq_annual <- predict(glm_freq5, newdata = annual_data(test), type = "response")
test$pure_prem   <- test$freq_annual * sev_per_reported

print(quantile(test$pure_prem, c(0.01, 0.1, 0.5, 0.9, 0.99, 0.999, 1)))

print(test %>%
        arrange(desc(pure_prem)) %>%
        select(pure_prem, DrivAge, VehAge, BonusMalus, VehPower, VehGas, Region, Density) %>%
        head(10))
