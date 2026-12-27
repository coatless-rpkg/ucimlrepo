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
  status <- if (is.list(reply)) reply$status
  if (!is.null(status) && status != 200) {
    uci_unavailable("The UCI ML Repository replied: ", reply$message, status = status)
  }
  if (is.null(status) || is.null(reply$data)) {
    uci_unavailable(
      "The UCI ML Repository sent an unexpected reply. ",
      "It may be down for maintenance."
    )
  }

  reply$data
}

# A data file as a data frame, with the column names as they are in the file.
# `variables` is what UCI lists as the columns, with their roles.
uci_csv <- function(url, variables = NULL) {
  resp <- uci_perform(httr2::request(url))
  body <- if (httr2::resp_has_body(resp)) httr2::resp_body_raw(resp) else raw()

  # R itself skips a byte order mark only when the session uses UTF-8.
  if (identical(body[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) {
    body <- body[-(1:3)]
  }
  file <- tempfile(fileext = ".csv")
  on.exit(unlink(file))
  writeBin(body, file)

  df <- tryCatch(read_csv_rows(file, variables), error = function(e) {
    uci_unavailable("Could not read ", url, "\n", conditionMessage(e))
  })
  if (nrow(df) == 0) {
    uci_unavailable("There is no data to read in ", url)
  }

  df
}

# Read a CSV file whose rows may have more or fewer values than its header has
# names. `read.csv()` alone takes the first column as row names, breaks a long
# row in two, or fails. Here a value stays in its row and its place.
read_csv_rows <- function(file, variables = NULL) {
  # A row with line breaks in quotes counts as NA up to its last line.
  values <- utils::count.fields(file, sep = ",", quote = "\"", comment.char = "")
  values <- values[!is.na(values)][-1]
  if (length(values) == 0) {
    return(data.frame())
  }

  con <- file(file, "r")
  on.exit(close(con))
  header <- scan(
    con, "",
    sep = ",", quote = "\"", nlines = 1, strip.white = TRUE, quiet = TRUE,
    na.strings = character(), encoding = "UTF-8"
  )
  if (length(variables$name) > 0 && !any(trimws(header) %in% variables$name)) {
    stop("It has none of the columns that UCI lists.")
  }

  # Continues after the header. NaN is how UCI writes a missing value, also in
  # columns of text.
  width <- max(values, length(header))
  df <- utils::read.csv(
    con,
    header = FALSE,
    col.names = paste0("V", seq_len(width)),
    na.strings = c("NA", "NaN", ""),
    encoding = "UTF-8"
  )

  # Names go to the columns from the left, and a column without one stays `V7`,
  # for example. When every row is longer than the header, the target is still the
  # last column, so a target that is named last goes there. An empty last column
  # only means that the rows end with a comma.
  last <- length(header)
  place <- seq_len(last)
  targets <- variables$name[variables$role %in% "Target"]
  if (all(values > last) && trimws(header[last]) %in% targets && !all(is.na(df[[width]]))) {
    place[last] <- width
  }
  names(df)[place] <- header

  mismatched <- sum(values != last)
  if (mismatched > 0) {
    unnamed <- setdiff(seq_len(width), place)
    warning(
      "Rows that do not match the ", last, " column names in the data file: ",
      mismatched, " of ", length(values), ".\n",
      "Some values may be under the wrong name, see ?fetch_ucirepo.",
      if (length(unnamed) > 0) {
        paste0("\nColumns without a name: ", toString(names(df)[unnamed]))
      },
      call. = FALSE
    )
  }

  df
}

uci_perform <- function(req) {
  # Give up on a server that goes quiet, but not on a large file that is still
  # arriving. `timeout` is R's own option for downloads. It can be Inf, while
  # libcurl counts milliseconds in an integer.
  timeout <- min(getOption("timeout"), .Machine$integer.max %/% 1000L)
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
