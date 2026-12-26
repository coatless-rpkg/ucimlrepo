#' List the Data Sets That Can Be Fetched
#'
#' Lists the data sets in the UCI ML Repository that [fetch_ucirepo()] can
#' import. These are about a third of the repository. The others have no single
#' data file and are only on the UCI website.
#'
#' Without arguments you get all of them. Arguments narrow the list down and can
#' be combined.
#'
#' @param filter Character. A selection made by UCI: `"python"`, the default, for
#'   everything that can be imported, or `"aim-ahead"` for health data sets
#'   picked for the AIM-AHEAD program.
#' @param search Character. Text to look for in the names. Part of a name is
#'   enough, and upper and lower case do not matter.
#' @param area Character. A subject area: `"biology"`, `"business"`,
#'   `"climate and environment"`, `"computer science"`, `"engineering"`,
#'   `"games"`, `"health and medicine"`, `"law"`, `"physics and chemistry"`,
#'   `"social science"` or `"other"`.
#'
#' @return
#' A data frame with one row per data set:
#'
#' - **id**: Integer. ID of the data set, for use in [fetch_ucirepo()].
#' - **name**: Character. Name of the data set.
#' - **url**: Character. Address of the data file.
#'
#' With `filter = "aim-ahead"` it also has a **description** and the address of
#' an example in Python, **demo_notebook**.
#'
#' If UCI cannot be reached, does not know the `filter` or `area`, or has no
#' match, you get a message that says which, and a data frame without rows.
#'
#' @seealso [fetch_ucirepo()] to import a data set from the list.
#'
#' @export
#' @examples
#' # Search by name
#' list_available_datasets(search = "heart")
#'
#' # List a subject area
#' list_available_datasets(area = "social science")
#'
#' # Combine the two
#' list_available_datasets(search = "wine", area = "business")
#'
#' # Without arguments, the list holds everything that can be fetched
#' available <- list_available_datasets()
#' nrow(available)
list_available_datasets <- function(filter, search, area) {
  # Only what was asked for. It is kept with the result, for the printed title.
  asked <- list()
  if (!missing(filter)) asked$filter <- tolower(check_string(filter, "filter"))
  if (!missing(search)) asked$search <- tolower(check_string(search, "search"))
  if (!missing(area)) asked$area <- check_string(area, "area")

  or_empty(list_datasets(asked), empty_search_response())
}

list_datasets <- function(asked) {
  # Without a filter, UCI also lists the data sets that cannot be imported.
  query <- utils::modifyList(list(filter = "python"), asked)

  records <- uci_json(API_LIST_URL, query)
  if (length(records) == 0) {
    uci_unavailable("No UCI data sets", describe_query(asked))
  }

  sets <- text_table(records)
  sets$id <- as.integer(sets$id)

  new_list(sets, asked)
}

new_list <- function(sets, asked = list()) {
  attr(sets, "filter") <- asked$filter
  attr(sets, "search") <- asked$search
  attr(sets, "area") <- asked$area
  class(sets) <- c("ucimlrepo_list_of_available_datasets", "data.frame")
  sets
}

# What list_available_datasets() returns when there is nothing to list.
empty_search_response <- function() {
  new_list(data.frame(id = integer(), name = character(), url = character()))
}

check_string <- function(x, arg) {
  if (!is.character(x) || length(x) != 1 || is.na(x)) {
    stop("`", arg, "` must be a single string.", call. = FALSE)
  }
  x
}

# Such as: for search "nino", area "climate and environment"
describe_query <- function(asked) {
  if (length(asked) == 0) {
    return("")
  }
  paste0(" for ", paste0(names(asked), ' "', unlist(asked), '"', collapse = ", "))
}

#' @export
print.ucimlrepo_list_of_available_datasets <- function(x, ...) {
  if (!all(c("id", "name") %in% names(x))) {
    return(invisible(NextMethod()))
  }

  kept <- intersect(c("filter", "search", "area"), names(attributes(x)))
  asked <- describe_query(attributes(x)[kept])
  if (nrow(x) == 0) {
    cat("No UCI data sets", asked, "\n", sep = "")
    return(invisible(x))
  }

  # One line per data set. As a data frame, a long name would push the ids into
  # a block of their own.
  cat(count(nrow(x), "UCI data set"), asked, "\n\n", sep = "")
  ids <- format(c("id", x$id), justify = "right")
  cat(paste0(" ", ids, "  ", c("name", x$name)), sep = "\n")

  others <- setdiff(names(x), c("id", "name"))
  cat("\n", if (length(others) > 0) paste0("More columns: ", toString(others), "\n"), sep = "")
  cat("To fetch one: fetch_ucirepo(id = ", x$id[1], ")\n", sep = "")

  invisible(x)
}
