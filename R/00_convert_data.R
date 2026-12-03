library(foreign)

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)

freq <- read.arff("data/raw/freMTPL2freq.arff")
sev  <- read.arff("data/raw/freMTPL2sev.arff")

freq$IDpol <- as.integer(as.character(freq$IDpol))
sev$IDpol  <- as.integer(as.character(sev$IDpol))

write.csv(freq, "data/raw/freMTPL2freq.csv", row.names = FALSE)
write.csv(sev,  "data/raw/freMTPL2sev.csv",  row.names = FALSE)

str(freq)
print(c(freq_rows = nrow(freq), sev_rows = nrow(sev)))
print(head(freq))
