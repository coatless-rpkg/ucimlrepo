# Save real replies from the UCI ML Repository, so that the tests and vignettes
# run the package's own code without a connection.
#
# Run from the package root:
#   Rscript data-raw/record-uci.R
#
# UCI edits its data sets now and then, so read the diff before committing it.

api <- "https://archive.ics.uci.edu/api"
files <- "https://archive.ics.uci.edu/static/public"

# `rows` keeps the header and that many lines of a CSV file. Bytes are saved as
# they arrive, byte order marks and line endings included.
record <- function(url, path, rows = NULL) {
  body <- httr2::resp_body_raw(httr2::req_perform(httr2::request(url)))
  if (!is.null(rows)) {
    line_ends <- which(body == charToRaw("\n"))
    body <- body[seq_len(line_ends[rows + 1])]
  }
  writeBin(body, path)
  message(path, " (", length(body), " bytes)")
}

# Tests ----
#
# Auto MPG:        an ID column, and variables listed in another order than the
#                  columns of the file.
# Parkinsons:      feature names used more than once.
# Stock Portfolio: the same names for features and for targets.
# Online News:     spaces in front of the variable names.
# Gender by Name:  neither an ID nor a target, and a byte order mark in the file.
# Diabetes:        in the repository, but with no file to import.

test_file <- function(name) file.path("tests/testthat/fixtures", name)

record(paste0(api, "/dataset?id=9"), test_file("auto-mpg.json"))
record(paste0(files, "/9/data.csv"), test_file("auto-mpg.csv"), rows = 10)
record(paste0(api, "/dataset?id=174"), test_file("parkinsons.json"))
record(paste0(files, "/174/data.csv"), test_file("parkinsons.csv"), rows = 10)
record(paste0(api, "/dataset?id=390"), test_file("stock-portfolio.json"))
record(paste0(files, "/390/data.csv"), test_file("stock-portfolio.csv"), rows = 10)
record(paste0(api, "/dataset?id=332"), test_file("online-news.json"))
record(paste0(files, "/332/data.csv"), test_file("online-news.csv"), rows = 3)
record(paste0(api, "/dataset?id=591"), test_file("gender-by-name.json"))
record(paste0(files, "/591/data.csv"), test_file("gender-by-name.csv"), rows = 5)
record(paste0(api, "/dataset?id=34"), test_file("diabetes.json"))

record(paste0(api, "/dataset?id=2000"), test_file("not-found-id.json"))
record(paste0(api, "/dataset?name=heart"), test_file("not-found-name.json"))

listing <- paste0(api, "/datasets/list?filter=python")
record(paste0(listing, "&area=climate%20and%20environment"), test_file("list-climate.json"))
record(paste0(listing, "&area=climate"), test_file("list-bad-area.json"))
record(paste0(api, "/datasets/list?filter=aim-ahead"), test_file("list-aim-ahead.json"))

# Vignettes ----
#
# Whole files, because the vignettes show their numbers. vignettes/recorded/replay.R
# looks for these names, and stops when a vignette asks for something else.

vignette_file <- function(name) file.path("vignettes/recorded", name)

record(paste0(listing, "&search=auto"),
  vignette_file("datasets-list-filter-python-search-auto.json"))
record(paste0(listing, "&search=heart"),
  vignette_file("datasets-list-filter-python-search-heart.json"))
record(paste0(listing, "&area=climate%20and%20environment"),
  vignette_file("datasets-list-filter-python-area-climate-and-environment.json"))
record(paste0(api, "/dataset?name=heart"), vignette_file("dataset-name-heart.json"))
record(paste0(api, "/dataset?id=9"), vignette_file("dataset-id-9.json"))
record(paste0(files, "/9/data.csv"), vignette_file("9-data.csv"))
record(paste0(api, "/dataset?id=45"), vignette_file("dataset-id-45.json"))
record(paste0(files, "/45/data.csv"), vignette_file("45-data.csv"))
