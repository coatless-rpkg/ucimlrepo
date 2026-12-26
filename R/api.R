# Requests to the UCI ML Repository
#
# Whatever goes wrong between here and UCI signals one condition class,
# `ucimlrepo_unavailable`. The exported functions catch it with `or_empty()`,
# which shows its message and returns an empty result.

API_DATASET_URL <- "https://archive.ics.uci.edu/api/dataset"
API_LIST_URL <- "https://archive.ics.uci.edu/api/datasets/list"

# The `data` part of a JSON reply.
uci_json <- function(url, query = list()) {
  resp <- uci_perform(httr2::req_url_query(httr2::request(url), !!!query))

  # UCI labels its JSON as plain text, so the content type is not checked.
  reply <- tryCatch(
    httr2::resp_body_json(resp, check_type = FALSE),
    error = function(e) NULL
  )

  # Errors arrive with HTTP status 200 too. The status that counts is in the body.
  if (!is.list(reply) || is.null(reply$status)) {
    uci_unavailable(
      "The UCI ML Repository sent an unexpected reply. ",
      "It may be down for maintenance."
    )
  }
  if (reply$status != 200) {
    uci_unavailable("The UCI ML Repository replied: ", reply$message, status = reply$status)
  }

  reply$data
}

# A data file as a data frame, with the column names as they are in the file.
uci_csv <- function(url) {
  resp <- uci_perform(httr2::request(url))

  file <- tempfile(fileext = ".csv")
  on.exit(unlink(file))

  df <- tryCatch({
    writeBin(httr2::resp_body_raw(resp), file)
    # NaN is how UCI writes a missing value, also in columns of text.
    utils::read.csv(file, check.names = FALSE, na.strings = c("NA", "NaN", ""))
  }, error = function(e) data.frame())

  if (nrow(df) == 0) {
    uci_unavailable("There is no data to read in ", url)
  }

  df
}

uci_perform <- function(req) {
  # Give up on a server that goes quiet, but not on a large file that is still
  # arriving. `timeout` is R's own option for downloads.
  timeout <- getOption("timeout")
  req <- httr2::req_options(
    req,
    connecttimeout = timeout,
    low_speed_limit = 1,
    low_speed_time = timeout
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  resp <- tryCatch(httr2::req_perform(req), error = function(e) {
    while (!is.null(e$parent)) e <- e$parent
    uci_unavailable("Could not reach the UCI ML Repository.\n", conditionMessage(e))
  })

  if (httr2::resp_status(resp) != 200) {
    uci_unavailable(
      "The UCI ML Repository answered with HTTP ", httr2::resp_status(resp),
      " (", httr2::resp_status_desc(resp), ") for ", resp$url
    )
  }

  resp
}

# `status` is the one in the body of UCI's reply, when there is one.
uci_unavailable <- function(..., status = NULL) {
  stop(errorCondition(paste0(...), class = "ucimlrepo_unavailable", status = status))
}

# The value of `expr`, or `empty` with a message when UCI is unavailable.
or_empty <- function(expr, empty) {
  tryCatch(expr, ucimlrepo_unavailable = function(e) {
    message(conditionMessage(e))
    invisible(empty)
  })
}

# Records of a JSON reply as a data frame of text. UCI sends null for a gap.
text_table <- function(records) {
  fields <- unique(unlist(lapply(records, names)))
  columns <- lapply(fields, function(field) {
    vapply(records, function(record) {
      value <- record[[field]]
      if (is.null(value)) NA_character_ else toString(value)
    }, character(1))
  })
  names(columns) <- fields
  as.data.frame(columns)
}
