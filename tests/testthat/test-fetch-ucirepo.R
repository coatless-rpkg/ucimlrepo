test_that("a data set comes back split by role", {
  uci <- local_uci(json = "auto-mpg.json", csv = "auto-mpg.csv")

  auto <- fetch_ucirepo(id = 9)

  expect_equal(uci$urls, c(
    "https://archive.ics.uci.edu/api/dataset?id=9",
    "https://archive.ics.uci.edu/static/public/9/data.csv"
  ))
  expect_named(auto, c("data", "metadata", "variables"))
  expect_named(auto$data, c("ids", "features", "targets", "original", "headers"))

  # The file starts with car_name and ends with mpg. The variables are listed in
  # another order, which is the one the features follow.
  expect_named(auto$data$ids, "car_name")
  expect_named(auto$data$features, c(
    "displacement", "cylinders", "horsepower", "weight", "acceleration",
    "model_year", "origin"
  ))
  expect_named(auto$data$targets, "mpg")

  expect_equal(auto$data$ids$car_name[1], "chevrolet,chevelle,malibu")
  expect_equal(auto$data$features$weight[1:3], c(3504, 3693, 3436))
  expect_equal(auto$data$targets$mpg[1:3], c(18, 15, 18))

  expect_equal(dim(auto$data$original), c(10, 9))
  expect_equal(auto$data$headers, names(auto$data$original))
  expect_equal(auto$metadata$name, "Auto MPG")
  expect_null(auto$metadata$variables)
})

test_that("a data set can be fetched by name", {
  uci <- local_uci(json = "auto-mpg.json", csv = "auto-mpg.csv")

  auto <- fetch_ucirepo("auto mpg")

  expect_equal(uci$urls[1], "https://archive.ics.uci.edu/api/dataset?name=auto%20mpg")
  expect_equal(auto$metadata$uci_id, 9)
})

test_that("a role without variables is NULL", {
  local_uci(json = "gender-by-name.json", csv = "gender-by-name.csv")

  data <- fetch_ucirepo(id = 591)$data

  expect_null(data$ids)
  expect_null(data$targets)
  expect_named(data$features, c("Name", "Gender", "Count", "Probability"))
})

test_that("columns that share a name keep their own values", {
  local_uci(json = "parkinsons.json", csv = "parkinsons.csv")

  features <- fetch_ucirepo(id = 174)$data$features

  # MDVP:Jitter and MDVP:Shimmer are each in the file twice.
  expect_equal(unlist(features[1, 4:5], use.names = FALSE), c(0.00784, 0.00007))
  expect_equal(unlist(features[1, 9:10], use.names = FALSE), c(0.04374, 0.42600))
  expect_equal(anyDuplicated(names(features)), 0)
})

test_that("a name shared by a feature and a target gives each its own column", {
  local_uci(json = "stock-portfolio.json", csv = "stock-portfolio.csv")

  data <- fetch_ucirepo(id = 390)$data

  expect_equal(data$features[["Annual Return"]][1:2], c("13.90%", "14.30%"))
  expect_equal(data$targets[["Annual Return"]][1:2], c(0.532, 0.550))
  expect_equal(
    unlist(data$targets[1, ], use.names = FALSE),
    c(0.532, 0.478, 0.738, 0.800, 0.520, 0.412)
  )
})

test_that("spaces around a variable name do not matter", {
  local_uci(json = "online-news.json", csv = "online-news.csv")

  news <- fetch_ucirepo(id = 332)

  expect_equal(ncol(news$data$features), 58)
  expect_equal(news$data$features$n_tokens_title[1:3], c(12, 9, 9))
  expect_true(all(news$variables$name %in% names(news$data$original)))
})

test_that("the target stays the target when a name is missing in the file", {
  # The file of Lenses has six values in a row and five names. The one missing is
  # that of the tear production rate, which comes before the class.
  local_uci(json = "lenses.json", csv = "lenses.csv")

  expect_warning(lenses <- fetch_ucirepo(id = 58), "without a name: V5")

  expect_equal(as.vector(table(lenses$data$targets$class)), c(4, 5, 15))
  expect_equal(lenses$data$ids$id, 1:24)
  expect_named(lenses$data$features, c("age", "spectacle_prescription", "astigmatic"))
  expect_equal(
    lenses$data$headers,
    c("id", "age", "spectacle_prescription", "astigmatic", "V5", "class")
  )
})

test_that("a listed variable that is not in the file is named in a warning", {
  local_uci(json = "auto-mpg.json", csv = I("car_name,cylinders,mpg\nford torino,8,17\n"))

  expect_warning(auto <- fetch_ucirepo(id = 9), "displacement, horsepower, weight")

  expect_named(auto$data$features, "cylinders")
  expect_equal(auto$data$targets$mpg, 17)
})

test_that("`variables` has one row of text per variable", {
  local_uci(json = "auto-mpg.json", csv = "auto-mpg.csv")

  variables <- fetch_ucirepo(id = 9)$variables

  expect_named(variables, c(
    "name", "role", "type", "demographic", "description", "units", "missing_values"
  ))
  expect_equal(nrow(variables), 9)
  expect_true(all(vapply(variables, is.character, logical(1))))
  expect_equal(variables$name[variables$missing_values == "yes"], "horsepower")
  expect_true(all(is.na(variables$units)))
})

# Failures: a message, and an empty result with the same parts ----

test_that("an unknown id gives UCI's message and an empty result", {
  local_uci(json = "not-found-id.json")
  expect_message(result <- fetch_ucirepo(id = 2000), "Dataset with ID 2000 not found")
  expect_equal(nrow(result$data$original), 0)
})

test_that("an unknown name also points to the search", {
  local_uci(json = "not-found-name.json")
  expect_message(
    fetch_ucirepo(name = "heart"),
    'list_available_datasets(search = "heart")',
    fixed = TRUE
  )
})

test_that("a data set without a file to import points to its page", {
  local_uci(json = "diabetes.json")
  expect_message(
    result <- fetch_ucirepo(id = 34),
    "https://archive.ics.uci.edu/dataset/34/diabetes",
    fixed = TRUE
  )
  expect_equal(nrow(result$variables), 0)
})

test_that("a data file that cannot be downloaded gives an empty result", {
  local_uci(json = "auto-mpg.json", csv = NULL)
  expect_message(result <- fetch_ucirepo(id = 9), "HTTP 404")
  expect_equal(nrow(result$data$original), 0)
})

test_that("a page in place of the data file gives an empty result", {
  local_uci(json = "auto-mpg.json", csv = I("<html>\n<p>Back soon, we hope</p>\n</html>\n"))
  expect_message(result <- fetch_ucirepo(id = 9), "none of the columns that UCI lists")
  expect_equal(nrow(result$data$original), 0)
})

test_that("no connection gives a message and an empty result", {
  local_uci_offline()
  expect_message(result <- fetch_ucirepo(id = 9), "Could not reach")
  expect_equal(nrow(result$data$original), 0)

  # A search would not help here.
  shown <- capture.output(fetch_ucirepo(name = "heart"), type = "message")
  expect_no_match(shown, "list_available_datasets", all = TRUE)
})

test_that("an empty result has the parts of a full one", {
  local_uci(json = "auto-mpg.json", csv = "auto-mpg.csv")
  full <- fetch_ucirepo(id = 9)
  local_uci_offline()
  empty <- suppressMessages(fetch_ucirepo(id = 9))

  expect_equal(class(empty), class(full))
  expect_named(empty, names(full))
  expect_named(empty$data, names(full$data))
  expect_named(empty$metadata, names(full$metadata))
  expect_named(empty$metadata$additional_info, names(full$metadata$additional_info))
  expect_named(empty$variables, names(full$variables))
})

# Arguments ----

test_that("calls that name no single data set are errors", {
  uci <- local_uci()

  expect_error(fetch_ucirepo(), "`name` or `id`")
  expect_error(fetch_ucirepo(name = "iris", id = 53), "not both")

  expect_error(fetch_ucirepo(53), "`name` must be a single string")
  expect_error(fetch_ucirepo(name = c("iris", "wine")), "`name` must be a single string")
  expect_error(fetch_ucirepo(name = NA_character_), "`name` must be a single string")

  expect_error(fetch_ucirepo(id = "53"), "`id` must be a single whole number")
  expect_error(fetch_ucirepo(id = c(53, 109)), "`id` must be a single whole number")
  expect_error(fetch_ucirepo(id = 5.3), "`id` must be a single whole number")
  expect_error(fetch_ucirepo(id = NA_real_), "`id` must be a single whole number")

  expect_length(uci$urls, 0)
})
