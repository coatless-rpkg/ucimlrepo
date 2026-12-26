# The real server, to notice when UCI changes its replies. Every other test uses
# saved ones.

skip_if_uci_is_down <- function() {
  skip_on_cran()
  tryCatch(
    uci_perform(httr2::request(API_LIST_URL)),
    ucimlrepo_unavailable = function(e) skip(conditionMessage(e))
  )
}

test_that("a data set can be found and fetched", {
  skip_if_uci_is_down()

  found <- list_available_datasets(search = "iris")
  expect_true(53 %in% found$id)

  iris_uci <- fetch_ucirepo(id = 53)
  expect_equal(iris_uci$metadata$name, "Iris")
  expect_equal(dim(iris_uci$data$features), c(150, 4))
  expect_equal(dim(iris_uci$data$targets), c(150, 1))
})

test_that("a repeated column name still gives the right column", {
  skip_if_uci_is_down()

  data <- fetch_ucirepo(id = 390)$data
  expect_equal(unname(as.list(data$targets)), unname(as.list(data$original[15:20])))
})

test_that("UCI still explains what it cannot find", {
  skip_if_uci_is_down()

  expect_message(fetch_ucirepo(name = "no such data set"), "list_available_datasets")
  expect_message(list_available_datasets(area = "no such area"), "Valid subject areas")
})
