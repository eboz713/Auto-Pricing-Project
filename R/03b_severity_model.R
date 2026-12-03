library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test

sev_raw  <- read_claims()
cl_train <- sev_raw[sev_raw$IDpol %in% train$IDpol, ]

print(quantile(cl_train$ClaimAmount, c(0.5, 0.9, 0.99, 0.995, 0.999, 1)))

cap <- 35000

sev_pol <- sev_raw %>%
  mutate(amt = pmin(ClaimAmount, cap)) %>%
  group_by(IDpol) %>%
  summarise(n_claims = n(), total = sum(amt), .groups = "drop") %>%
  mutate(avg_claim = total / n_claims)

sev_train <- inner_join(train, sev_pol, by = "IDpol")
sev_test  <- inner_join(test,  sev_pol, by = "IDpol")
print(c(sev_train = nrow(sev_train), sev_test = nrow(sev_test)))

glm_sev <- glm(
  avg_claim ~ DrivAgeBand + VehAgeBand + BonusBand2 + VehGas + logDensity + VehPower_f,
  weights = n_claims, family = Gamma(link = "log"), data = sev_train
)
print(summary(glm_sev))
print(drop1(glm_sev, test = "F"))

glm_sev2 <- glm(
  avg_claim ~ DrivAgeBand + VehAgeBand + BonusBand2 + VehPower_f,
  weights = n_claims, family = Gamma(link = "log"), data = sev_train
)

cut_drv <- function(x) cut(x, breaks = c(17, 20, 70, Inf))
sev_train$DrivSev <- cut_drv(sev_train$DrivAge)
sev_test$DrivSev  <- cut_drv(sev_test$DrivAge)

glm_sev3 <- glm(
  avg_claim ~ DrivSev + VehAgeBand + BonusBand2 + VehPower_f,
  weights = n_claims, family = Gamma(link = "log"), data = sev_train
)

mu_null <- weighted.mean(sev_train$avg_claim, sev_train$n_claims)
td <- function(m) {
  gamma_dev(sev_test$avg_claim,
            predict(m, newdata = sev_test, type = "response"),
            sev_test$n_claims)
}

print(c(null = gamma_dev(sev_test$avg_claim, mu_null, sev_test$n_claims),
        sev  = td(glm_sev),
        sev2 = td(glm_sev2),
        sev3 = td(glm_sev3)))
print(drop1(glm_sev2, test = "F"))

set.seed(2026)
sev_train$cv    <- sample(1:5, nrow(sev_train), replace = TRUE)
sev_train$Young <- as.integer(sev_train$DrivAge <= 20)

cv_dev <- function(formula = NULL) {
  sum(sapply(1:5, function(k) {
    tr <- sev_train[sev_train$cv != k, ]
    va <- sev_train[sev_train$cv == k, ]
    if (is.null(formula)) {
      mu <- weighted.mean(tr$avg_claim, tr$n_claims)
    } else {
      m  <- glm(formula, weights = n_claims, family = Gamma(link = "log"), data = tr)
      mu <- predict(m, newdata = va, type = "response")
    }
    gamma_dev(va$avg_claim, mu, va$n_claims)
  }))
}

print(c(null  = cv_dev(),
        young = cv_dev(avg_claim ~ Young),
        sev3  = cv_dev(avg_claim ~ DrivSev + VehAgeBand + BonusBand2 + VehPower_f)))

fit_sev_cap <- function(cap_value) {
  sp <- sev_raw %>%
    mutate(amt = pmin(ClaimAmount, cap_value)) %>%
    group_by(IDpol) %>%
    summarise(n_claims = n(), total = sum(amt), .groups = "drop") %>%
    mutate(avg_claim = total / n_claims)
  d <- inner_join(train, sp, by = "IDpol")
  glm(avg_claim ~ DrivAgeBand + VehAgeBand + BonusBand2 + VehPower_f,
      weights = n_claims, family = Gamma(link = "log"), data = d)
}

caps  <- c(15000, 35000, 100000)
fits  <- lapply(caps, fit_sev_cap)
coefs <- sapply(fits, coef)
colnames(coefs) <- as.character(caps)
print(round(exp(coefs), 3))
print(sapply(fits, function(m) summary(m)$dispersion))

excess_ratio <- sum(pmax(cl_train$ClaimAmount - cap, 0)) / sum(cl_train$ClaimAmount)
print(excess_ratio)

ex <- pmax(cl_train$ClaimAmount - cap, 0)
print(sum(cl_train$ClaimAmount > cap))
print(sum(sort(ex, decreasing = TRUE)[1:10]) / sum(ex))
print(sapply(c(15000, 35000, 100000, 250000), function(k)
  sum(pmax(cl_train$ClaimAmount - k, 0)) / sum(cl_train$ClaimAmount)))

cl_seg <- cl_train %>%
  inner_join(select(train, IDpol, DrivAge), by = "IDpol") %>%
  mutate(DrivSev = cut(DrivAge, breaks = c(17, 20, 70, Inf)))

print(cl_seg %>%
        group_by(DrivSev) %>%
        summarise(claims = n(),
                  excess_ratio = sum(pmax(ClaimAmount - cap, 0)) / sum(ClaimAmount),
                  .groups = "drop"))

print(cl_seg %>%
        filter(ClaimAmount > cap) %>%
        group_by(DrivSev) %>%
        summarise(n_over_cap = n(), largest = max(ClaimAmount),
                  share_from_largest = max(ClaimAmount - cap) / sum(ClaimAmount - cap),
                  .groups = "drop"))

print(cl_seg %>%
        group_by(DrivSev) %>%
        summarise(claims = n(), over_cap = sum(ClaimAmount > cap),
                  rate = over_cap / claims, .groups = "drop"))

print(fisher.test(matrix(c(8, 515 - 8, 84, 19329 - 84), nrow = 2, byrow = TRUE)))

lim <- c(35000, 100000, 250000, 1e6, Inf)
m   <- sapply(lim, function(L) mean(pmin(cl_train$ClaimAmount, L)))
print(data.frame(limit = lim, mean_severity = round(m), factor_vs_35k = round(m / m[1], 3)))
