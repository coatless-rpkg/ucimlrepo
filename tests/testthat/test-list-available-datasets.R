test_that("the list has one row per data set and plain columns", {
  uci <- local_uci(json = "list-climate.json")

  sets <- list_available_datasets(area = "climate and environment")

  expect_equal(
    uci$urls,
    "https://archive.ics.uci.edu/api/datasets/list?filter=python&area=climate%20and%20environment"
  )
  expect_s3_class(sets, "data.frame")
  expect_named(sets, c("id", "name", "url"))
  expect_identical(sets$id, c(122L, 146L, 155L, 162L, 172L, 381L))
  expect_identical(sets$name[1:2], c("El Nino", "Statlog (Landsat Satellite)"))
  expect_equal(attr(sets, "area"), "climate and environment")
  expect_null(attr(sets, "search"))
})

test_that("the list can be sorted and saved", {
  local_uci(json = "list-climate.json")
  sets <- list_available_datasets(area = "climate and environment")

  expect_equal(sets[order(sets$name), "id"][1:2], c(381, 155))

  file <- tempfile(fileext = ".csv")
  on.exit(unlink(file), add = TRUE)
  write.csv(sets, file, row.names = FALSE)
  expect_equal(read.csv(file)$name, sets$name)
})

test_that("search and filter are sent in lower case", {
  uci <- local_uci(json = "list-climate.json")
  list_available_datasets(filter = "Python", search = "WINE")
  expect_match(uci$urls, "?filter=python&search=wine", fixed = TRUE)
})

test_that("ids are numbers where UCI sends text, and extra columns are kept", {
  local_uci(json = "list-aim-ahead.json")

  sets <- list_available_datasets(filter = "aim-ahead")

  expect_identical(sets$id[1:2], c(45L, 189L))
  expect_named(sets, c("id", "name", "description", "url", "demo_notebook"))
  expect_equal(sets$description[1], "Predict presence/absence of heart disease")
  expect_true(anyNA(sets$demo_notebook))
})

# Failures: a message, and an empty list with the same columns ----

test_that("a value UCI does not know gives its list of valid ones", {
  local_uci(json = "list-bad-area.json")
  expect_message(
    sets <- list_available_datasets(area = "climate"),
    "Valid subject areas: [biology,business,climate and environment",
    fixed = TRUE
  )
  expect_equal(nrow(sets), 0)
  expect_named(sets, c("id", "name", "url"))
})

test_that("a search without matches says what was searched for", {
  local_uci(json = I('{"status":200,"statusText":"OK","data":[]}'))
  expect_message(sets <- list_available_datasets(search = "zzzz"), 'search "zzzz"')
  expect_equal(nrow(sets), 0)
})

test_that("no connection gives a message and an empty list", {
  local_uci_offline()
  expect_message(sets <- list_available_datasets(), "Could not reach")
  expect_equal(nrow(sets), 0)
})

test_that("arguments that are not a single string are errors", {
  uci <- local_uci()
  expect_error(list_available_datasets(search = 5), "`search` must be a single string")
  expect_error(list_available_datasets(area = c("law", "games")), "`area` must be a single string")
  expect_error(list_available_datasets(filter = NA_character_), "`filter` must be a single string")
  expect_length(uci$urls, 0)
})

# Printing ----

test_that("printing keeps each data set on one line", {
  local_uci(json = "list-climate.json")
  sets <- list_available_datasets(area = "climate and environment")

  expect_equal(capture.output(print(sets)), c(
    '6 UCI data sets for area "climate and environment"',
    "",
    "  id  name",
    " 122  El Nino",
    " 146  Statlog (Landsat Satellite)",
    " 155  Cloud",
    " 162  Forest Fires",
    " 172  Ozone Level Detection",
    " 381  Beijing PM2.5",
    "",
    "More columns: url",
    "To fetch one: fetch_ucirepo(id = 122)"
  ))
  capture.output(expect_invisible(print(sets)))
})

test_that("printing says what was asked for", {
  local_uci(json = "list-aim-ahead.json")
  sets <- list_available_datasets(filter = "aim-ahead", search = "disease")
  expect_output(print(sets), 'UCI data sets for filter "aim-ahead", search "disease"', fixed = TRUE)
})

test_that("printing works on part of a list", {
  local_uci(json = "list-climate.json")
  sets <- list_available_datasets(area = "climate and environment")

  expect_output(print(sets[2, ]), "^1 UCI data set for area")
  expect_output(print(sets[2, ]), "fetch_ucirepo(id = 146)", fixed = TRUE)
  expect_output(print(sets["name"]), "Beijing PM2.5")
  expect_output(print(sets["url"]), "static/public/381")
  expect_no_match(capture.output(print(sets[c("id", "name")])), "More columns")
})

test_that("printing an empty list says that it is empty", {
  local_uci_offline()
  empty <- suppressMessages(list_available_datasets())
  expect_equal(capture.output(print(empty)), "No UCI data sets")
})
