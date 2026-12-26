# Answer requests to UCI with the replies saved in this folder, so that the
# vignettes show real output but build without a connection. The replies come
# from data-raw/record-uci.R in the source repository.

options(httr2_mock = function(req) {
  # https://archive.ics.uci.edu/api/dataset?id=9 is in dataset-id-9.json
  name <- sub("^https://archive.ics.uci.edu/(api|static/public)/", "", req$url)
  name <- gsub("[^a-z0-9.]+", "-", tolower(utils::URLdecode(name)))
  if (!grepl("\\.csv$", name)) name <- paste0(name, ".json")
  file <- file.path("recorded", name)

  if (!file.exists(file)) {
    # Not a condition of class "error", which the package would catch and turn
    # into a message. This one stops the build.
    text <- paste0("No saved reply for ", req$url, ". Add it to data-raw/record-uci.R.")
    stop(structure(class = c("no_saved_reply", "condition"), list(message = text, call = NULL)))
  }

  httr2::response(
    url = req$url,
    headers = "Content-Type: text/plain;charset=UTF-8",
    body = readBin(file, "raw", file.size(file))
  )
})
