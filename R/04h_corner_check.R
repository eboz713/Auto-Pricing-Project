library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq4 <- readRDS("data/glm_freq4.rds")
glm_freq5 <- readRDS("data/glm_freq5.rds")

corner_check <- function(m) {
  test$pred_claims  <- predict(m, newdata = test,  type = "response")
  train$pred_claims <- predict(m, newdata = train, type = "response")
  test$freq_annual  <- predict(m, newdata = annual_data(test), type = "response")

  cut99 <- quantile(test$freq_annual, 0.99)
  top1 <- test %>%
    filter(freq_annual >= cut99) %>%
    summarise(policies = n(), exposure = sum(Exposure),
              actual_claims = sum(ClaimNb), pred_claims = sum(pred_claims),
              ratio = actual_claims / pred_claims)

  corner <- bind_rows(
    train %>% filter(VehAge == 0, BonusMalus > 100) %>% mutate(set = "train"),
    test  %>% filter(VehAge == 0, BonusMalus > 100) %>% mutate(set = "test")
  ) %>%
    group_by(set) %>%
    summarise(policies = n(), exposure = sum(Exposure),
              actual_claims = sum(ClaimNb), pred_claims = sum(pred_claims),
              ratio = actual_claims / pred_claims, .groups = "drop")

  list(top_1_percent = as.data.frame(top1), new_vehicle_high_bonus_malus = as.data.frame(corner))
}

cat("\nglm_freq4\n")
print(corner_check(glm_freq4))
cat("\nglm_freq5\n")
print(corner_check(glm_freq5))
