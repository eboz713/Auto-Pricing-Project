library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

base_freq <- sum(train$ClaimNb) / sum(train$Exposure)
dev_flat  <- poisson_dev(test$ClaimNb, base_freq * test$Exposure) / nrow(test)

glm_expo <- glm(ClaimNb ~ log(Exposure), offset = log(Exposure),
                family = poisson(link = "log"), data = train)
dev_expo <- dev_per_policy(glm_expo, test)

dev_glm <- dev_per_policy(glm_freq5, test)

results <- data.frame(
  model    = c("Flat frequency", "Exposure only", "Final model (glm_freq5)"),
  deviance = c(dev_flat, dev_expo, dev_glm)
)
results$improvement_vs_flat_pct <- 100 * (1 - results$deviance / dev_flat)
results$improvement_vs_expo_pct <- 100 * (1 - results$deviance / dev_expo)
print(results)
