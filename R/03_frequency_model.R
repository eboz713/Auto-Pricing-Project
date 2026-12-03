library(DBI)
library(RSQLite)
library(dplyr)
source("R/helpers.R")

con <- dbConnect(SQLite(), "data/freMTPL2.sqlite")
model_data <- dbGetQuery(con, "SELECT * FROM model_data")
dbDisconnect(con)

set.seed(2026)
model_data$fold <- sample(c("train", "test"), nrow(model_data),
                          replace = TRUE, prob = c(0.8, 0.2))
saveRDS(model_data[, c("IDpol", "fold")], "data/split.rds")
print(table(model_data$fold))

model_data <- add_features(model_data)
for (v in factor_vars) {
  model_data <- set_base(model_data, v)
}

train <- filter(model_data, fold == "train")
test  <- filter(model_data, fold == "test")

glm_freq <- glm(
  ClaimNb ~ DrivAgeBand + VehAgeBand + BonusBand + VehPower_f +
            VehGas + VehBrand + Area + logDensity + Region,
  offset = log(Exposure),
  family = poisson(link = "log"),
  data   = train
)
print(summary(glm_freq))
print(c(fitted = sum(fitted(glm_freq)), actual = sum(train$ClaimNb)))
print(drop1(glm_freq, test = "Chisq"))
print(sum(residuals(glm_freq, type = "pearson")^2) / df.residual(glm_freq))

expo_diag <- train %>%
  filter(VehAge <= 2) %>%
  mutate(VehGroup = ifelse(VehAge == 0, "age 0", "age 1-2"),
         ExpoBand = cut(Exposure, c(0, 0.1, 0.25, 0.5, 0.75, 1))) %>%
  group_by(VehGroup, ExpoBand) %>%
  summarise(exposure = sum(Exposure), claims = sum(ClaimNb),
            frequency = claims / exposure, .groups = "drop")
print(as.data.frame(expo_diag))

glm_freq2 <- update(glm_freq, . ~ . + log(Exposure))
print(summary(glm_freq2)$coefficients["log(Exposure)", ])
print(exp(coef(glm_freq2)["VehAgeBand(-1,0]"]))
print(AIC(glm_freq, glm_freq2))

glm_freq2b <- update(glm_freq2, . ~ . + VehNew:log(Exposure))
print(AIC(glm_freq2, glm_freq2b))
print(summary(glm_freq2b)$coefficients["log(Exposure):VehNew", ])

glm_freq3 <- glm(
  ClaimNb ~ DrivAgeBand + VehAgeBand + BonusBand2 + VehPowerBand +
            VehGas + BrandGrp + Region + logDensity +
            log(Exposure) + VehNew:log(Exposure),
  offset = log(Exposure),
  family = poisson(link = "log"),
  data   = train
)
print(AIC(glm_freq2b, glm_freq3))
print(drop1(glm_freq3, test = "Chisq"))
print(sum(residuals(glm_freq3, type = "pearson")^2) / df.residual(glm_freq3))
print(add1(glm_freq3, scope = . ~ . + VehPower_f + BonusBand + VehBrand + Area, test = "Chisq"))

print(train %>% group_by(BrandGrp) %>%
        summarise(policies = n(), mean_exposure = mean(Exposure),
                  pct_new_vehicle = mean(VehAge == 0), .groups = "drop"))

glm_freq4 <- glm(
  ClaimNb ~ DrivAgeBand + VehAgeBand + BonusBand2 + VehPower_f +
            VehGas + Region + logDensity +
            log(Exposure) + VehNew:log(Exposure),
  offset = log(Exposure),
  family = poisson(link = "log"),
  data   = train
)
print(AIC(glm_freq2b, glm_freq3, glm_freq4))
print(BIC(glm_freq2b, glm_freq3, glm_freq4))
print(drop1(glm_freq4, test = "Chisq"))
print(sum(residuals(glm_freq4, type = "pearson")^2) / df.residual(glm_freq4))

print(c(glm_freq2b = dev_per_policy(glm_freq2b, test),
        glm_freq3  = dev_per_policy(glm_freq3, test),
        glm_freq4  = dev_per_policy(glm_freq4, test)))

glm_freq5 <- update(glm_freq4, . ~ . + VehNew:HighBM)
print(anova(glm_freq4, glm_freq5, test = "Chisq"))
print(exp(coef(glm_freq5)["VehNew:HighBM"]))
print(c(glm_freq4 = dev_per_policy(glm_freq4, test),
        glm_freq5 = dev_per_policy(glm_freq5, test)))

saveRDS(list(train = train, test = test), "data/model_sets.rds")
saveRDS(glm_freq4, "data/glm_freq4.rds")
saveRDS(glm_freq5, "data/glm_freq5.rds")
