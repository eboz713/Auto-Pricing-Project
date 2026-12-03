library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

dir.create("excel", showWarnings = FALSE)

xl <- glm_freq5$xlevels
cf <- coef(glm_freq5)
ci <- confint.default(glm_freq5)

rel <- do.call(rbind, lapply(names(xl), function(v) {
  do.call(rbind, lapply(xl[[v]], function(lv) {
    nm <- paste0(v, lv)
    is_base <- (lv == xl[[v]][1])
    if (!is_base && !(nm %in% names(cf))) stop("Coefficient not found: ", nm)
    data.frame(
      factor     = v,
      level      = lv,
      relativity = if (is_base) 1 else unname(exp(cf[nm])),
      lower      = if (is_base) NA else unname(exp(ci[nm, 1])),
      upper      = if (is_base) NA else unname(exp(ci[nm, 2])),
      base_level = is_base
    )
  }))
}))
write.csv(rel, "excel/freq_relativities.csv", row.names = FALSE)

ref_density <- median(train$Density)
b_ld        <- unname(cf["logDensity"])
base_rate   <- unname(exp(cf["(Intercept)"] + b_ld * log(ref_density)))

other <- data.frame(
  item = c("density_exponent", "new_vehicle_bm_over_100_multiplier",
           "exposure_exponent_all_vehicles", "exposure_exponent_extra_new_vehicles"),
  value = c(b_ld, unname(exp(cf["VehNew:HighBM"])),
            unname(cf["log(Exposure)"]), unname(cf["log(Exposure):VehNew"])),
  how_to_use = c("density relativity = (Density / reference density) ^ value",
                 "multiply the premium by this when VehAge = 0 and BonusMalus > 100",
                 "annual rate multiplier for a policy of length t = t ^ value (full year = 1)",
                 "for new vehicles (VehAge = 0), add this to the line above before applying")
)
base <- data.frame(item = c("reference_density", "base_annual_frequency"),
                   value = c(ref_density, base_rate))
write.csv(rbind(base, other[, 1:2]), "excel/freq_base_and_terms.csv", row.names = FALSE)
write.csv(other, "excel/freq_other_terms_notes.csv", row.names = FALSE)

print(table(rel$factor))
print(rel[rel$base_level, c("factor", "level")])
print(c(reference_density = ref_density, base_rate = base_rate))

ref <- data.frame(Exposure = 1, VehNew = 0L, HighBM = 0L, logDensity = log(ref_density))
for (v in names(xl)) ref[[v]] <- factor(xl[[v]][1], levels = xl[[v]])
print(c(from_predict = unname(predict(glm_freq5, newdata = ref, type = "response")),
        from_table   = base_rate))
