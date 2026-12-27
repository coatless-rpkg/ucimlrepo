dataset_url <- "https://archive.ics.uci.edu/api/dataset"
csv_url <- "https://archive.ics.uci.edu/static/public/9/data.csv"

# A real request to this computer, also where the environment names a proxy.
request_here <- function(port) {
  old <- Sys.getenv("no_proxy")
  on.exit(Sys.setenv(no_proxy = old))
  Sys.setenv(no_proxy = "127.0.0.1")
  uci_json(paste0("http://127.0.0.1:", port, "/"))
}

test_that("uci_json() sends the query and returns the data of the reply", {
  uci <- local_uci(json = "auto-mpg.json")

  data <- uci_json(dataset_url, list(id = 9))

  expect_equal(uci$urls, "https://archive.ics.uci.edu/api/dataset?id=9")
  expect_equal(data$name, "Auto MPG")
})

test_that("uci_json() reports an error that UCI sends with HTTP status 200", {
  local_uci(json = "not-found-id.json")
  expect_error(
    uci_json(dataset_url, list(id = 2000)),
    "Dataset with ID 2000 not found",
    class = "ucimlrepo_unavailable"
  )
})

test_that("uci_json() reports a reply that is not JSON", {
  local_uci(json = I("<html><body>Down for maintenance</body></html>"))
  expect_error(uci_json(dataset_url), "unexpected reply", class = "ucimlrepo_unavailable")
})

test_that("uci_json() reports JSON without a status or without data", {
  local_uci(json = I('"hello"'))
  expect_error(uci_json(dataset_url), "unexpected reply", class = "ucimlrepo_unavailable")

  local_uci(json = I('{"status": 200, "statusText": "OK"}'))
  expect_error(uci_json(dataset_url), "unexpected reply", class = "ucimlrepo_unavailable")
})

test_that("an HTTP error names the status and the address", {
  local_uci(json = I("{}"), csv = I("a\n1\n"), status = 503)
  expect_error(uci_json(dataset_url), "HTTP 503 (Service Unavailable)", fixed = TRUE,
    class = "ucimlrepo_unavailable")
  expect_error(uci_csv(csv_url), csv_url, fixed = TRUE, class = "ucimlrepo_unavailable")
})

test_that("a refused connection is reported with its reason", {
  # Nothing listens on port 9.
  expect_error(request_here(9), "Could not reach.*127\\.0\\.0\\.1",
    class = "ucimlrepo_unavailable")
})

test_that("the `timeout` option can be Inf", {
  old <- options(timeout = Inf)
  on.exit(options(old), add = TRUE)
  # The closed port is what stops this request, not the option.
  expect_error(request_here(9), "127\\.0\\.0\\.1", class = "ucimlrepo_unavailable")
})

test_that("a server that never answers is given up on after the `timeout` option", {
  skip_on_cran()
  port <- 49152L + Sys.getpid() %% 10000L
  silent <- serverSocket(port)
  on.exit(close(silent), add = TRUE)
  old <- options(timeout = 1)
  on.exit(options(old), add = TRUE)

  took <- system.time(
    expect_error(request_here(port), "Could not reach", class = "ucimlrepo_unavailable")
  )
  expect_lt(took[["elapsed"]], 20)
})

test_that("uci_csv() keeps column names as UCI sends them", {
  uci <- local_uci(csv = I("a b,x,x,NA\n1,2,3,4\n"))

  df <- uci_csv(csv_url)

  expect_equal(uci$urls, csv_url)
  expect_identical(names(df), c("a b", "x", "x", "NA"))
  expect_equal(unlist(df, use.names = FALSE), 1:4)
})

test_that("uci_csv() reads UTF-8 in any session", {
  # Files can start with a byte order mark, which is no part of the first name.
  # In a UTF-8 session, R would skip the mark by itself.
  old <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", old), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")
  local_uci(csv = I("\ufeffname,price (\u00a5)\nZo\u00eb,2\n"))

  df <- uci_csv(csv_url)

  expect_identical(names(df), c("name", "price (\u00a5)"))
  expect_identical(df$name, "Zo\u00eb")
})

test_that("uci_csv() reads a gap as NA, and nothing else", {
  # UCI writes NaN for a missing value, in columns of text as well.
  local_uci(csv = I("number,text,blank,code\n1,NaN,b,None\nNaN,yes,,-\n3,no,a,?\n"))

  df <- uci_csv(csv_url)

  expect_identical(df$number, c(1L, NA, 3L))
  expect_identical(df$text, c(NA, "yes", "no"))
  expect_identical(df$blank, c("b", NA, "a"))
  expect_identical(df$code, c("None", "-", "?"))
})

test_that("uci_csv() warns when rows and column names do not match", {
  # Two names are missing.
  local_uci(csv = I("a,b\n1,2,3,4\n5,6,7,8\n"))
  expect_warning(
    df <- uci_csv(csv_url),
    "match the 2 column names in the data file: 2 of 2.*without a name: V3, V4"
  )
  expect_equal(df, data.frame(a = c(1, 5), b = c(2, 6), V3 = c(3, 7), V4 = c(4, 8)))

  # There is a name too many, as in Lymphography (id 63).
  local_uci(csv = I("a,b,c\n1,2\n3,4\n"))
  expect_warning(df <- uci_csv(csv_url), "match the 3 column names in the data file: 2 of 2")
  expect_equal(df, data.frame(a = c(1, 3), b = c(2, 4), c = NA))
})

test_that("uci_csv() gives the last column to a target that is named last", {
  variables <- data.frame(name = c("a", "b", "y"), role = c("Feature", "Feature", "Target"))

  # A name is missing, as in Lenses (id 58).
  local_uci(csv = I("a,b,y\n1,2,3,4\n5,6,7,8\n"))
  expect_warning(df <- uci_csv(csv_url, variables), "without a name: V3")
  expect_equal(df, data.frame(a = c(1, 5), b = c(2, 6), V3 = c(3, 7), y = c(4, 8)))

  # No name is missing. The rows just end with a comma.
  local_uci(csv = I("a,b,y\n1,2,3,\n5,6,7,\n"))
  expect_warning(df <- uci_csv(csv_url, variables), "without a name: V4")
  expect_equal(df$y, c(3, 7))

  # Only one row is longer, as in Echocardiogram (id 38).
  local_uci(csv = I("a,b,y\n1,2,3\n5,6,7,8\n"))
  expect_warning(df <- uci_csv(csv_url, variables), "without a name: V4")
  expect_equal(df$y, c(3, 7))
})

test_that("uci_csv() keeps a row with too many values in one piece", {
  # As in Echocardiogram (id 38), where it is row 50.
  local_uci(csv = I(paste(c("a,b", rep("1,2", 6), "3,4,5"), collapse = "\n")))

  expect_warning(df <- uci_csv(csv_url), "match the 2 column names in the data file: 1 of 7")

  expect_equal(nrow(df), 7)
  expect_equal(unlist(df[7, ], use.names = FALSE), 3:5)
})

test_that("uci_csv() accepts line breaks in quotes, blank lines and gaps", {
  local_uci(csv = I('"a\nb",c\n"1, 2",3\n"4\n5",\n\n6,#7\n'))

  expect_silent(df <- uci_csv(csv_url))

  expect_identical(names(df), c("a\nb", "c"))
  expect_identical(df[[1]], c("1, 2", "4\n5", "6"))
  expect_identical(df$c, c("3", NA, "#7"))
})

test_that("uci_csv() reports a file without rows", {
  local_uci(csv = I("a,b\n"))
  expect_error(uci_csv(csv_url), "no data", class = "ucimlrepo_unavailable")

  local_uci(csv = I(""))
  expect_error(uci_csv(csv_url), "no data", class = "ucimlrepo_unavailable")
})

test_that("uci_csv() reports a page that arrives in place of the data file", {
  local_uci(csv = I("<!DOCTYPE html>\n<html>\n<p>Back soon, we hope</p>\n</html>\n"))
  expect_error(
    uci_csv(csv_url, data.frame(name = "mpg", role = "Target")),
    "Could not read .*data\\.csv\nIt has none of the columns",
    class = "ucimlrepo_unavailable"
  )
})
