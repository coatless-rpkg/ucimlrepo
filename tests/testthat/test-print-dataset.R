test_that("printing shows the size, the columns of each role and what else is there", {
  local_uci(json = "auto-mpg.json", csv = "auto-mpg.csv")
  auto <- fetch_ucirepo(id = 9)

  expect_equal(capture.output(print(auto)), c(
    "UCI data set 9: Auto MPG",
    "10 rows, 9 columns",
    "",
    "$data$ids        1 column: car_name",
    "$data$features   7 columns: displacement, cylinders, horsepower, weight,",
    "                 acceleration, model_year, origin",
    "$data$targets    1 column: mpg",
    "$data$original   9 columns: all of the above",
    "$variables       what each column means",
    "$metadata        where the data comes from"
  ))
  capture.output(expect_invisible(print(auto)))
})

test_that("printing cuts a long list and names the columns that have no role", {
  local_uci(json = "online-news.json", csv = "online-news.csv")

  output <- paste(capture.output(print(fetch_ucirepo(id = 332))), collapse = "\n")

  expect_match(output, "58 columns: n_tokens_title,", fixed = TRUE)
  expect_match(output, "num_imgs and 50 more", fixed = TRUE)
  expect_match(output, "61 columns: all of the above and timedelta", fixed = TRUE)
})

test_that("printing names a column that UCI does not list", {
  # As Case_ID in Glioma Grading (id 759).
  rows <- readLines(test_path("fixtures", "auto-mpg.csv"))
  with_id <- paste0(c("Case_ID", seq_along(rows[-1])), ",", rows, collapse = "\n")
  local_uci(json = "auto-mpg.json", csv = I(with_id))

  output <- capture.output(print(fetch_ucirepo(id = 9)))

  expect_match(output, "10 columns: all of the above and Case_ID", fixed = TRUE, all = FALSE)
})

test_that("printing works where numbers have a decimal comma", {
  old <- options(OutDec = ",")
  on.exit(options(old), add = TRUE)
  expect_silent(rows <- count(12345, "row"))
  expect_equal(rows, "12,345 rows")
  expect_silent(shorten(as.character(1:12345)))
})

test_that("printing says when a role has no columns", {
  local_uci(json = "gender-by-name.json", csv = "gender-by-name.csv")

  output <- capture.output(print(fetch_ucirepo(id = 591)))

  expect_equal(output[4], "$data$ids        none")
  expect_equal(output[6], "$data$targets    none")
})

test_that("printing an empty result says that it is empty", {
  local_uci_offline()
  empty <- suppressMessages(fetch_ucirepo(id = 9))
  expect_output(print(empty), "^Nothing was fetched")
})

test_that("printing copes with a part that was removed", {
  local_uci(json = "auto-mpg.json", csv = "auto-mpg.csv")
  auto <- fetch_ucirepo(id = 9)
  auto$data$original <- NULL
  auto$variables <- NULL
  expect_output(print(auto), "Auto MPG")
})
