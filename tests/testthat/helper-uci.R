# Answer requests to UCI with saved replies for the rest of the calling test.
#
# `json` and `csv` name files in fixtures/, or hold the reply itself when wrapped
# in I(). A request with no reply gets HTTP 404. As on the real server, JSON
# arrives labelled as plain text. Returns an environment whose `urls` lists the
# requests made.
local_uci <- function(json = NULL, csv = NULL, status = 200, env = parent.frame()) {
  log <- new.env()
  log$urls <- character()
  httr2::local_mocked_responses(function(req) {
    log$urls <- c(log$urls, req$url)
    reply <- if (grepl("\\.csv$", req$url)) csv else json
    if (is.null(reply)) {
      return(httr2::response(status_code = 404, url = req$url))
    }
    httr2::response(
      status_code = status,
      url = req$url,
      headers = "Content-Type: text/plain;charset=UTF-8",
      body = if (inherits(reply, "AsIs")) charToRaw(reply) else read_fixture(reply)
    )
  }, env = env)
  log
}

# Make every request fail the way it does without a connection.
local_uci_offline <- function(env = parent.frame()) {
  httr2::local_mocked_responses(function(req) {
    stop("Could not resolve host: archive.ics.uci.edu")
  }, env = env)
}

read_fixture <- function(name) {
  path <- testthat::test_path("fixtures", name)
  readBin(path, "raw", file.size(path))
}
