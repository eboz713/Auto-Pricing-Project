library(dplyr)
source("R/helpers.R")

glm_freq5 <- readRDS("data/glm_freq5.rds")

nm <- names(coef(glm_freq5))
print(nm[grepl("Exposure", nm) | grepl("VehAgeBand\\(-1,0\\]", nm) | grepl("HighBM", nm)])

b0 <- unname(coef(glm_freq5)["VehAgeBand(-1,0]"])
g  <- unname(coef(glm_freq5)["log(Exposure)"])
b1 <- unname(coef(glm_freq5)["log(Exposure):VehNew"])
b2 <- unname(coef(glm_freq5)["VehNew:HighBM"])

e <- c(1, 0.5, 0.25, 0.1)
print(data.frame(
  exposure                      = e,
  age0_rel_BM_100_or_less       = exp(b0 + b1 * log(e)),
  age0_rel_BM_over_100          = exp(b0 + b1 * log(e) + b2),
  annual_rate_vs_fullyear_other = e^g,
  annual_rate_vs_fullyear_age0  = e^(g + b1)
))
