library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

sev_raw  <- read_claims()
cl_train <- sev_raw[sev_raw$IDpol %in% train$IDpol, ]
cl_test  <- sev_raw[sev_raw$IDpol %in% test$IDpol, ]

lim <- 250000
sev_per_reported <- sum(pmin(cl_train$ClaimAmount, lim)) / sum(train$ClaimNb)
actual_loss      <- sum(pmin(cl_test$ClaimAmount, lim))

test$freq_annual <- predict(glm_freq5, newdata = annual_data(test), type = "response")
test$pred_claims <- predict(glm_freq5, newdata = test, type = "response")
test$pure_prem   <- test$freq_annual * sev_per_reported

print(c(reported_claims = sum(train$ClaimNb), claims_with_amount = nrow(cl_train),
        share_with_amount = nrow(cl_train) / sum(train$ClaimNb)))

print(c(sev_per_reported = sev_per_reported,
        sev_per_recorded = mean(pmin(cl_train$ClaimAmount, lim))))

print(summary(test$pure_prem))

print(c(actual        = actual_loss,
        pred_reported = sum(test$pred_claims) * sev_per_reported,
        pred_recorded = sum(test$pred_claims) * mean(pmin(cl_train$ClaimAmount, lim))))

print(sum(test$pred_claims) / sum(test$ClaimNb))

print(c(sev_test  = actual_loss / sum(test$ClaimNb),
        sev_train = sev_per_reported))

print(c(expected_over = sum(cl_train$ClaimAmount > lim) / nrow(cl_train) * nrow(cl_test),
        observed_over = sum(cl_test$ClaimAmount > lim)))

print(data.frame(
  measure = c("Actual loss per exposure-year (test)",
              "Predicted loss per exposure-year (test)",
              "Mean full-year pure premium (Exposure = 1)"),
  value   = c(actual_loss / sum(test$Exposure),
              sum(test$pred_claims) * sev_per_reported / sum(test$Exposure),
              mean(test$pure_prem))
))
