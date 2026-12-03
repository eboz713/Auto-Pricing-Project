library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq4 <- readRDS("data/glm_freq4.rds")
glm_freq5 <- readRDS("data/glm_freq5.rds")

corner_ratio <- function(m, df) {
  d <- df[df$VehAge == 0 & df$BonusMalus > 100, ]
  sum(d$ClaimNb) / sum(predict(m, newdata = d, type = "response"))
}

print(anova(glm_freq4, glm_freq5, test = "Chisq"))
print(exp(coef(glm_freq5)["VehNew:HighBM"]))

print(data.frame(
  model              = c("glm_freq4", "glm_freq5"),
  test_deviance      = c(dev_per_policy(glm_freq4, test), dev_per_policy(glm_freq5, test)),
  corner_ratio_train = c(corner_ratio(glm_freq4, train),  corner_ratio(glm_freq5, train)),
  corner_ratio_test  = c(corner_ratio(glm_freq4, test),   corner_ratio(glm_freq5, test))
))
