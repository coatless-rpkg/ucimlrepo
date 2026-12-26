# Save real replies from the UCI ML Repository, so that the tests and vignettes
# run the package's own code without a connection.
#
# Run from the package root:
#   Rscript data-raw/record-uci.R
#
# UCI edits its data sets now and then, so read the diff before committing it.

api <- "https://archive.ics.uci.edu/api"
files <- "https://archive.ics.uci.edu/static/public"

# `rows` keeps the header and that many lines of a CSV file.
record <- function(url, path, rows = NULL) {
  body <- httr2::resp_body_string(httr2::req_perform(httr2::request(url)))
  if (!is.null(rows)) {
    lines <- strsplit(body, "\r?\n")[[1]]
    body <- paste0(utils::head(lines, rows + 1), "\n", collapse = "")
  }
  writeBin(charToRaw(body), path)
  message(path, " (", file.size(path), " bytes)")
}

# Tests ----
#
# Auto MPG:        an ID column, and variables listed in another order than the
#                  columns of the file.
# Parkinsons:      feature names used more than once.
# Stock Portfolio: the same names for features and for targets.
# Diabetes:        in the repository, but with no file to import.

test_file <- function(name) file.path("tests/testthat/fixtures", name)

record(paste0(api, "/dataset?id=9"), test_file("auto-mpg.json"))
record(paste0(files, "/9/data.csv"), test_file("auto-mpg.csv"), rows = 10)
record(paste0(api, "/dataset?id=174"), test_file("parkinsons.json"))
record(paste0(files, "/174/data.csv"), test_file("parkinsons.csv"), rows = 10)
record(paste0(api, "/dataset?id=390"), test_file("stock-portfolio.json"))
record(paste0(files, "/390/data.csv"), test_file("stock-portfolio.csv"), rows = 10)
record(paste0(api, "/dataset?id=34"), test_file("diabetes.json"))

record(paste0(api, "/dataset?id=2000"), test_file("not-found-id.json"))
record(paste0(api, "/dataset?name=heart"), test_file("not-found-name.json"))

listing <- paste0(api, "/datasets/list?filter=python")
record(paste0(listing, "&area=climate%20and%20environment"), test_file("list-climate.json"))
record(paste0(listing, "&area=climate"), test_file("list-bad-area.json"))
record(paste0(api, "/datasets/list?filter=aim-ahead"), test_file("list-aim-ahead.json"))
