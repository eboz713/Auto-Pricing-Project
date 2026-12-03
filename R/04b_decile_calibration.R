library(dplyr)
library(ggplot2)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

test$pred_claims <- predict(glm_freq5, newdata = test, type = "response")
test$freq_annual <- predict(glm_freq5, newdata = annual_data(test), type = "response")
test$decile      <- ntile(test$freq_annual, 10)

calib <- test %>%
  group_by(decile) %>%
  summarise(policies       = n(),
            exposure       = sum(Exposure),
            actual_claims  = sum(ClaimNb),
            pred_claims    = sum(pred_claims),
            actual_freq    = actual_claims / exposure,
            predicted_freq = pred_claims / exposure,
            ratio          = actual_claims / pred_claims,
            .groups = "drop")

print(as.data.frame(calib))

dir.create("report/figures", recursive = TRUE, showWarnings = FALSE)
write.csv(calib, "report/calibration_deciles.csv", row.names = FALSE)

p <- ggplot(calib, aes(x = decile)) +
  geom_line(aes(y = actual_freq,     colour = "Actual"))    +
  geom_point(aes(y = actual_freq,    colour = "Actual"))    +
  geom_line(aes(y = predicted_freq,  colour = "Predicted")) +
  geom_point(aes(y = predicted_freq, colour = "Predicted")) +
  scale_x_continuous(breaks = 1:10) +
  labs(title = "Claim frequency by predicted-risk decile (test set)",
       x = "Predicted risk decile (1 = lowest)",
       y = "Claims per policy-year", colour = NULL)
print(p)
ggsave("report/figures/calibration_deciles.png", p, width = 7, height = 4)
