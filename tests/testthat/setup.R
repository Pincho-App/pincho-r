# Test setup for pincho package
#
# Provides helper functions and constants used across test files.

test_token <- "test-token-abc12345"
test_base_url <- "https://test-api.pincho.app"

#' Create a test client with mock configuration
#'
#' @param token Override token (default: test_token).
#' @param base_url Override base URL (default: test_base_url).
#' @param ... Additional arguments passed to PinchoClient$new().
#' @return A PinchoClient instance configured for testing.
test_client <- function(token = test_token, base_url = test_base_url, ...) {
  PinchoClient$new(token = token, base_url = base_url, ...)
}

#' Create a mock httr2 response
#'
#' @param status HTTP status code.
#' @param body List to encode as JSON response body.
#' @param headers Named list of response headers.
#' @return A mock httr2 response object.
mock_response <- function(status = 200L, body = list(), headers = list()) {
  resp <- httr2::response_json(
    status_code = status,
    body = body,
    headers = headers
  )
  resp
}
