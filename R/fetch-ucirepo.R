#' Fetch a Data Set from the UCI ML Repository
#'
#' Downloads one data set and returns it as data frames, together with what UCI
#' records about the data set and about each of its variables.
#'
#' Give either `name` or `id`, not both.
#'
#' @param name Character. Full name of the data set, such as `"iris"`. Upper and
#'   lower case do not matter. To search for part of a name, use
#'   [list_available_datasets()].
#' @param id Integer. ID of the data set, such as `53`. It is in the `id` column
#'   of [list_available_datasets()] and in the address of the data set's page.
#'
#' @return
#' A list with three parts. Printing it shows a short summary.
#'
#' \if{html}{\figure{fetched-data-set.svg}{options: class="only-light" style="width:100\%;background:white;border-radius:8px" alt="Parts of a fetched data set: data with ids, features, targets, original and headers; variables with one row per column; and metadata about where the data comes from"}\figure{fetched-data-set-dark.svg}{options: class="only-dark" style="width:100\%;display:none" alt="Parts of a fetched data set: data with ids, features, targets, original and headers; variables with one row per column; and metadata about where the data comes from"}}
#'
#' - **data**: The data itself.
#'   - **ids**: Data frame of the ID columns, or `NULL` if there are none.
#'   - **features**: Data frame of the feature columns, or `NULL`.
#'   - **targets**: Data frame of the target columns, or `NULL`.
#'   - **original**: Data frame of all columns, as they are in UCI's file.
#'   - **headers**: Column names of `original`.
#' - **metadata**: What UCI records about the data set. A field UCI has no
#'   answer for is `NULL` or an empty list.
#'   - **uci_id**: ID of the data set.
#'   - **name**: Name of the data set.
#'   - **repository_url**: Address of its page on the UCI website.
#'   - **data_url**: Address of the data file.
#'   - **abstract**: Short description.
#'   - **area**: Subject area, such as health and medicine.
#'   - **tasks**: Machine learning tasks, such as classification.
#'   - **characteristics**: Kinds of data, such as multivariate or time-series.
#'   - **num_instances**: Number of rows, according to UCI. The file can have
#'     more or fewer.
#'   - **num_features**: Number of feature columns.
#'   - **feature_types**: Types of the features, such as real or categorical.
#'   - **demographics**: Demographic traits among the variables, such as age.
#'   - **target_col**: Names of the target columns.
#'   - **index_col**: Names of the ID columns.
#'   - **has_missing_values**: `"yes"` or `"no"`.
#'   - **missing_values_symbol**: How the data file marks a missing value.
#'   - **year_of_dataset_creation**: Year the data set was made.
#'   - **last_updated**: Date of UCI's last change to the data set.
#'   - **dataset_doi**: DOI of the data set.
#'   - **creators**: Names of the people who made it.
#'   - **intro_paper**: Paper that introduced the data set, with `title`,
#'     `authors`, `venue`, `year`, `DOI` and `URL` among its fields.
#'   - **external_url**: Address of the data set elsewhere. Only there for data
#'     sets that UCI links to.
#'   - **additional_info**: Longer texts: `summary`, `purpose`, `funded_by`,
#'     `instances_represent`, `recommended_data_splits`, `sensitive_data`,
#'     `preprocessing_description`, `variable_info` and `citation`.
#' - **variables**: Data frame with one row per variable. Every column is text,
#'   and `NA` where UCI has no answer.
#'   - **name**: Name of the variable, which is its column in `original`.
#'   - **role**: `"ID"`, `"Feature"`, `"Target"` or `"Other"`. Variables in the
#'     role `"Other"` are only in `original`.
#'   - **type**: Such as `"Continuous"`, `"Integer"` or `"Categorical"`.
#'   - **demographic**: Demographic trait it records, such as `"Age"`.
#'   - **description**: What the variable means, often with the codes it uses.
#'   - **units**: Unit of measurement.
#'   - **missing_values**: `"yes"` or `"no"`.
#'
#' @section When nothing can be fetched:
#' If UCI cannot be reached, does not have the data set, or has no file to import
#' for it, you get a message that says which, and a result with the same parts
#' and no rows. In a script, `nrow(x$data$original) == 0` tells the two apart.
#'
#' A download is given up once nothing has arrived for as many seconds as R's
#' `timeout` option. To wait longer, use for example `options(timeout = 300)`.
#'
#' @section Missing values:
#' UCI's files write `NaN` for a missing value, or leave the cell empty. Both are
#' `NA` in the data frames, whether the column holds numbers or text. A few
#' files, such as the one of Adult (id 2), use `?` instead. UCI does not declare
#' it, so it stays as it is.
#'
#' @section Repeated column names:
#' A few files use the same name for more than one column. `original` keeps those
#' names. Within `features` or `targets`, later copies get a number, such as
#' `MDVP:Jitter` and `MDVP:Jitter.1`.
#'
#' @section Rows that do not match the column names:
#' In a few files, such as the one of Lenses (id 58), rows have more or fewer
#' values than the file has column names. You get all values and a warning,
#' because some of them may be under the wrong name.
#'
#' Names go to the columns from the left. The one exception is a target that is
#' named last in a file where every row has too many values. It gets the last
#' column. A column without a name is called `V5`, for example, and is only in
#' `original`. To check the names, compare `original` with
#' `metadata$additional_info$variable_info`, where UCI often describes the
#' columns in order.
#'
#' @seealso [list_available_datasets()] to find a data set.
#'
#' @export
#' @examples
#' # Fetch by name
#' iris_uci <- fetch_ucirepo(name = "iris")
#' iris_uci
#'
#' # All columns, or only those of one role
#' head(iris_uci$data$original)
#' head(iris_uci$data$features)
#' head(iris_uci$data$targets)
#'
#' # What each column means
#' iris_uci$variables
#'
#' # Fetch the same data set by ID
#' iris_uci <- fetch_ucirepo(id = 53)
fetch_ucirepo <- function(name, id) {
  if (missing(name) && missing(id)) {
    stop("Give the `name` or `id` of a data set.")
  }
  if (!missing(name) && !missing(id)) {
    stop("Give either `name` or `id`, not both.")
  }

  if (missing(id)) {
    if (!is.character(name) || length(name) != 1 || is.na(name)) {
      stop("`name` must be a single string. Use `id` for a number.")
    }
    query <- list(name = name)
  } else {
    if (!is.numeric(id) || length(id) != 1 || !is.finite(id) || id %% 1 != 0) {
      stop("`id` must be a single whole number.")
    }
    query <- list(id = format(id, scientific = FALSE))
  }

  or_empty(fetch_dataset(query), empty_fetch_response())
}

fetch_dataset <- function(query) {
  metadata <- find_dataset(query)

  if (is.null(metadata$data_url)) {
    uci_unavailable(
      '"', metadata$name, '" (id ', metadata$uci_id, ") has no data file to import.\n",
      "See ", metadata$repository_url, " for other ways to get it."
    )
  }

  variables <- text_table(metadata$variables)
  variables$name <- trimws(variables$name)
  original <- uci_csv(metadata$data_url, variables)
  metadata$variables <- NULL

  new_dataset(
    data = c(
      split_by_role(original, variables),
      list(original = original, headers = names(original))
    ),
    metadata = metadata,
    variables = variables
  )
}

# UCI finds a name only when it matches in full, so say how to search.
find_dataset <- function(query) {
  tryCatch(uci_json(API_DATASET_URL, query), ucimlrepo_unavailable = function(e) {
    if (is.null(query$name) || !identical(e$status, 404L)) {
      stop(e)
    }
    uci_unavailable(
      conditionMessage(e), "\nNames must match in full. To search for part of a name, use\n",
      'list_available_datasets(search = "', query$name, '")'
    )
  })
}

# The columns of each role as a data frame, or NULL for a role without variables.
#
# Some files use a name for more than one column, so a name alone does not say
# which column is meant. `make.unique()` numbers the copies on both sides, which
# pairs the second `x` among the variables with the second `x` in the file.
split_by_role <- function(df, variables) {
  columns <- match(make.unique(variables$name), make.unique(trimws(names(df))))

  if (anyNA(columns)) {
    warning(
      "Listed by UCI but not in the data file: ",
      toString(variables$name[is.na(columns)]),
      call. = FALSE
    )
  }

  roles <- c(ids = "ID", features = "Feature", targets = "Target")
  lapply(roles, function(role) {
    of_role <- columns[which(variables$role == role & !is.na(columns))]
    if (length(of_role) > 0) df[, of_role, drop = FALSE]
  })
}

new_dataset <- function(data, metadata, variables) {
  structure(
    list(data = data, metadata = metadata, variables = variables),
    class = c("ucimlrepo_dataset", "list")
  )
}

# What fetch_ucirepo() returns when there is nothing to fetch.
empty_fetch_response <- function() {
  new_dataset(
    data = list(
      ids = data.frame(),
      features = data.frame(),
      targets = data.frame(),
      original = data.frame(),
      headers = character()
    ),
    metadata = list(
      uci_id = integer(),
      name = character(),
      repository_url = character(),
      data_url = character(),
      abstract = character(),
      area = character(),
      tasks = list(),
      characteristics = list(),
      num_instances = integer(),
      num_features = integer(),
      feature_types = list(),
      demographics = list(),
      target_col = list(),
      index_col = NULL,
      has_missing_values = character(),
      missing_values_symbol = character(),
      year_of_dataset_creation = integer(),
      last_updated = character(),
      dataset_doi = character(),
      creators = list(),
      intro_paper = list(
        title = character(),
        authors = character(),
        venue = character(),
        year = integer(),
        journal = character(),
        DOI = character(),
        URL = character()
      ),
      additional_info = list(
        summary = character(),
        purpose = NULL,
        funded_by = NULL,
        instances_represent = NULL,
        recommended_data_splits = NULL,
        sensitive_data = NULL,
        preprocessing_description = NULL,
        variable_info = character(),
        citation = NULL
      )
    ),
    variables = data.frame(
      name = character(),
      role = character(),
      type = character(),
      demographic = character(),
      description = character(),
      units = character(),
      missing_values = character()
    )
  )
}
