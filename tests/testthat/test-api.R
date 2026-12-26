dataset_url <- "https://archive.ics.uci.edu/api/dataset"
csv_url <- "https://archive.ics.uci.edu/static/public/9/data.csv"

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

test_that("uci_json() reports JSON without a status", {
  local_uci(json = I('"hello"'))
  expect_error(uci_json(dataset_url), "unexpected reply", class = "ucimlrepo_unavailable")
})

test_that("an HTTP error names the status and the address", {
  local_uci(json = I("{}"), csv = I("a\n1\n"), status = 503)
  expect_error(uci_json(dataset_url), "HTTP 503 (Service Unavailable)", fixed = TRUE,
    class = "ucimlrepo_unavailable")
  expect_error(uci_csv(csv_url), csv_url, fixed = TRUE, class = "ucimlrepo_unavailable")
})

test_that("a refused connection is reported with its reason", {
  # A real request: nothing listens on port 9 of this computer.
  expect_error(uci_json("http://127.0.0.1:9/"), "Could not reach.*127\\.0\\.0\\.1",
    class = "ucimlrepo_unavailable")
})

test_that("a server that never answers is given up on after the `timeout` option", {
  skip_on_cran()
  port <- 49152L + Sys.getpid() %% 10000L
  silent <- serverSocket(port)
  on.exit(close(silent), add = TRUE)
  old <- options(timeout = 1)
  on.exit(options(old), add = TRUE)

  took <- system.time(
    expect_error(uci_json(paste0("http://127.0.0.1:", port, "/")), "Could not reach",
      class = "ucimlrepo_unavailable")
  )
  expect_lt(took[["elapsed"]], 20)
})

test_that("uci_csv() keeps column names as UCI sends them", {
  uci <- local_uci(csv = I("a b,x,x\n1,2,3\n"))

  df <- uci_csv(csv_url)

  expect_equal(uci$urls, csv_url)
  expect_equal(names(df), c("a b", "x", "x"))
  expect_equal(unlist(df, use.names = FALSE), 1:3)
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
  # A name is missing, as in Lenses (id 58).
  local_uci(csv = I("id,age,class\n7,1,3,2\n8,1,1,3\n"))
  expect_warning(df <- uci_csv(csv_url), "names 3 columns, but 2 of its 2 rows")
  expect_equal(df, data.frame(id = 7:8, age = 1, class = c(3, 1), V4 = 2:3))

  # Two are missing, as in Statlog (Shuttle) (id 148).
  local_uci(csv = I("a,b\n1,2,3,4\n"))
  expect_warning(df <- uci_csv(csv_url), "names 2 columns, but 1 of its 1 rows")
  expect_equal(df, data.frame(a = 1, b = 2, V3 = 3, V4 = 4))

  # There is a name too many, as in Lymphography (id 63).
  local_uci(csv = I("a,b,c\n1,2\n3,4\n"))
  expect_warning(df <- uci_csv(csv_url), "names 3 columns, but 2 of its 2 rows")
  expect_equal(df, data.frame(a = c(1, 3), b = c(2, 4), c = NA))
})

test_that("uci_csv() keeps a row with too many values in one piece", {
  # As in Echocardiogram (id 38), where it is row 50.
  local_uci(csv = I(paste(c("a,b", rep("1,2", 6), "3,4,5"), collapse = "\n")))

  expect_warning(df <- uci_csv(csv_url), "names 2 columns, but 1 of its 7 rows")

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
