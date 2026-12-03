library(dplyr)
source("R/helpers.R")

sets  <- load_sets()
train <- sets$train
test  <- sets$test
glm_freq5 <- readRDS("data/glm_freq5.rds")

pick <- function(label, cond) {
  d <- test %>% arrange(IDpol) %>% filter({{ cond }}) %>% slice(1)
  if (nrow(d) == 0) {
    warning("No test policy found for: ", label)
    return(NULL)
  }
  d$label <- label
  d
}

sample_rows <- bind_rows(
  pick("New vehicle, BM 100 or less",       VehAge == 0 & BonusMalus <= 100),
  pick("New vehicle, BM above 100 (corner)", VehAge == 0 & BonusMalus > 100),
  pick("BM exactly 100, not new",           BonusMalus == 100 & VehAge > 0),
  pick("BM 101, not new",                   BonusMalus == 101 & VehAge > 0),
  pick("BM exactly 80",                     BonusMalus == 80),
  pick("Driver age exactly 20",             DrivAge == 20),
  pick("Oldest driver",                     DrivAge == max(DrivAge)),
  pick("Vehicle power above 12",            VehPower > 12),
  pick("Diesel, vehicle age over 15",       VehGas == "Diesel" & VehAge > 15),
  pick("Highest density",                   Density == max(Density)),
  pick("Lowest density",                    Density == min(Density))
)

sample_rows$r_annual_freq <- unname(predict(glm_freq5, newdata = annual_data(sample_rows),
                                            type = "response"))

out <- sample_rows %>%
  transmute(label, DrivAge, VehAge, BonusMalus, VehPower,
            VehGas = as.character(VehGas),
            Region = as.character(Region),
            Density, r_annual_freq)

print(as.data.frame(out), digits = 10)
dir.create("report", showWarnings = FALSE)
write.csv(out, "report/verification_sample.csv", row.names = FALSE)
