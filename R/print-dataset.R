#' @export
print.ucimlrepo_dataset <- function(x, ...) {
  if (length(x$metadata$uci_id) == 0) {
    cat("Nothing was fetched from the UCI ML Repository.\n")
    return(invisible(x))
  }

  original <- x$data$original
  without_role <- x$variables$name[x$variables$role %in% "Other"]

  cat("UCI data set ", x$metadata$uci_id, ": ", x$metadata$name, "\n", sep = "")
  cat(count(nrow(original), "row"), ", ", count(ncol(original), "column"), "\n\n", sep = "")

  parts <- c(
    "$data$ids" = list_columns(x$data$ids),
    "$data$features" = list_columns(x$data$features),
    "$data$targets" = list_columns(x$data$targets),
    "$data$original" = paste0(
      count(ncol(original), "column"), ": all of the above",
      if (length(without_role) > 0) paste(" and", shorten(without_role))
    ),
    "$variables" = "what each column means",
    "$metadata" = "where the data comes from"
  )
  cat(formatDL(names(parts), parts, width = getOption("width"), indent = 17), sep = "\n")

  invisible(x)
}

list_columns <- function(df) {
  if (is.null(df)) {
    return("none")
  }
  paste0(count(ncol(df), "column"), ": ", shorten(names(df)))
}

count <- function(n, noun) {
  if (is.null(n)) n <- 0
  paste0(format(n, big.mark = ","), " ", noun, if (n != 1) "s")
}

shorten <- function(names, max = 8) {
  if (length(names) <= max) {
    return(toString(names))
  }
  more <- format(length(names) - max, big.mark = ",")
  paste(toString(names[seq_len(max)]), "and", more, "more")
}
