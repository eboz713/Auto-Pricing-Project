library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

train$BMexcess <- pmax(train$BonusMalus - 100, 0) / 10
test$BMexcess  <- pmax(test$BonusMalus - 100, 0) / 10

print(c(train_over_150 = sum(train$BonusMalus > 150), test_over_150 = sum(test$BonusMalus > 150)))

glm_freq6 <- update(glm_freq5, . ~ . + BMexcess)

print(anova(glm_freq5, glm_freq6, test = "Chisq"))
print(exp(coef(glm_freq6)["BMexcess"]))

print(data.frame(model = c("glm_freq5", "glm_freq6"),
                 test_deviance = c(dev_per_policy(glm_freq5, test), dev_per_policy(glm_freq6, test))))
