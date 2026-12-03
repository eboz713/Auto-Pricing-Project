library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

train$pred_claims <- predict(glm_freq5, newdata = train, type = "response")
test$pred_claims  <- predict(glm_freq5, newdata = test,  type = "response")

print(
  bind_rows(train %>% mutate(set = "train"),
            test  %>% mutate(set = "test")) %>%
    filter(BonusMalus > 100) %>%
    mutate(group = case_when(
      VehAge == 0       ~ "a. new vehicle",
      BonusMalus <= 110 ~ "b. BM 101-110, not new",
      BonusMalus <= 125 ~ "c. BM 111-125, not new",
      TRUE              ~ "d. BM 126+, not new")) %>%
    group_by(set, group) %>%
    summarise(policies      = n(),
              exposure      = sum(Exposure),
              actual_claims = sum(ClaimNb),
              pred_claims   = sum(pred_claims),
              ratio         = actual_claims / pred_claims,
              .groups = "drop") %>%
    arrange(group, set) %>%
    as.data.frame()
)
