library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

sev_raw <- read_claims()

cl_train <- sev_raw %>%
  inner_join(select(train, IDpol, DrivAge, VehAge, BonusMalus, Region), by = "IDpol")
cl_test <- sev_raw[sev_raw$IDpol %in% test$IDpol, ]

print(cl_train %>% arrange(desc(ClaimAmount)) %>% head(10))

lims <- c(35000, 100000, 250000, 1e6)
print(data.frame(
  limit             = lims,
  train_claims_over = sapply(lims, function(L) sum(cl_train$ClaimAmount > L)),
  test_claims_over  = sapply(lims, function(L) sum(cl_test$ClaimAmount  > L))
))
