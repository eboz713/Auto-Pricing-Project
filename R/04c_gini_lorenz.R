library(dplyr)
library(ggplot2)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

test$freq_annual <- predict(glm_freq5, newdata = annual_data(test), type = "response")

o <- order(test$freq_annual)
x <- cumsum(test$Exposure[o]) / sum(test$Exposure)
y <- cumsum(test$ClaimNb[o])  / sum(test$ClaimNb)

x0 <- c(0, x)
y0 <- c(0, y)
auc  <- sum(diff(x0) * (head(y0, -1) + tail(y0, -1)) / 2)
gini <- 1 - 2 * auc
print(gini)

idx <- unique(c(seq(1, length(x), by = 100), length(x)))
lor <- data.frame(exposure_share = c(0, x[idx]), claim_share = c(0, y[idx]))

p <- ggplot(lor, aes(exposure_share, claim_share)) +
  geom_line() +
  geom_abline(linetype = "dashed") +
  labs(title = "Lorenz curve (test set)",
       subtitle = "Policies ordered from lowest to highest predicted risk",
       x = "Cumulative share of exposure", y = "Cumulative share of claims")
print(p)
dir.create("report/figures", recursive = TRUE, showWarnings = FALSE)
ggsave("report/figures/lorenz_curve.png", p, width = 5, height = 5)
