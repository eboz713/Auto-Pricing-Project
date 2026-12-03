library(DBI)
library(RSQLite)
source("R/run_sql.R")

freq <- read.csv("data/raw/freMTPL2freq.csv")
sev  <- read.csv("data/raw/freMTPL2sev.csv")

freq$IDpol <- as.integer(freq$IDpol)
sev$IDpol  <- as.integer(sev$IDpol)

con <- dbConnect(SQLite(), "data/freMTPL2.sqlite")
dbWriteTable(con, "freq_raw", freq, overwrite = TRUE)
dbWriteTable(con, "sev_raw",  sev,  overwrite = TRUE)

run_sql_file(con, "sql/01_data_quality.sql")
run_sql_file(con, "sql/02_build_model_table.sql")

print(dbListTables(con))
print(dbGetQuery(con, "SELECT COUNT(*) AS policies, SUM(Exposure) AS total_exposure,
                        SUM(ClaimNb) AS claims, SUM(ClaimNb) / SUM(Exposure) AS overall_frequency
                        FROM model_data"))

dbDisconnect(con)
