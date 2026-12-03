library(DBI)
library(RSQLite)

run_sql_file <- function(con, path) {
  sql <- paste(readLines(path), collapse = "\n")
  statements <- trimws(strsplit(sql, ";")[[1]])
  statements <- statements[statements != ""]
  for (stmt in statements) {
    if (grepl("^(SELECT|WITH)", toupper(stmt))) {
      cat("\n---", substr(gsub("\\s+", " ", stmt), 1, 70), "...\n")
      print(dbGetQuery(con, stmt))
    } else {
      dbExecute(con, stmt)
    }
  }
}
