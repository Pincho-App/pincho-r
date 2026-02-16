#' Build a base httr2 request for the Pincho API
#'
#' Configures authentication, user agent, timeout, retry logic, and error
#' handling. All Pincho-specific retry and error behavior is delegated to
#' httr2's built-in mechanisms via callbacks.
#'
#' @param token Bearer token.
#' @param base_url API base URL.
#' @param timeout Request timeout in seconds.
#' @param max_retries Maximum number of retries (httr2 max_tries = max_retries + 1).
#' @param path API endpoint path (e.g., "/send").
#' @return An httr2 request object.
#' @noRd
pincho_base_request <- function(token, base_url, timeout, max_retries, path) {
  version <- tryCatch(
    package_version_string(),
    error = function(e) "dev"
  )

  httr2::request(base_url) |>
    httr2::req_url_path_append(path) |>
    httr2::req_headers(Authorization = paste("Bearer", token)) |>
    httr2::req_user_agent(paste0("pincho-r/", version)) |>
    httr2::req_timeout(timeout) |>
    httr2::req_error(body = pincho_error_body) |>
    httr2::req_retry(
      max_tries = max_retries + 1L,
      is_transient = pincho_is_transient,
      backoff = pincho_backoff,
      after = pincho_after
    )
}

#' Determine if an HTTP response represents a transient error
#'
#' Rate limit (429) and server errors (5xx) are considered transient
#' and will be retried by httr2.
#'
#' @param resp An httr2 response object.
#' @return `TRUE` if the error is transient.
#' @noRd
pincho_is_transient <- function(resp) {
  status <- httr2::resp_status(resp)
  status == 429L || status >= 500L
}

#' Calculate backoff duration for retry attempts
#'
#' Uses exponential backoff: 1s, 2s, 4s, 8s, ... capped at 30s.
#' Matches the backoff strategy of all other Pincho SDKs.
#'
#' @param attempt The retry attempt number (1-based).
#' @return Number of seconds to wait.
#' @noRd
pincho_backoff <- function(attempt) {
  min(2^(attempt - 1L), 30)
}

#' Determine wait time from response headers after a transient error
#'
#' For 429 responses, checks the `Retry-After` header. Falls back to 5 seconds
#' for rate limits without a header.
#'
#' @param resp An httr2 response object.
#' @return Number of seconds to wait, or `NA` to use default backoff.
#' @noRd
pincho_after <- function(resp) {
  if (httr2::resp_status(resp) == 429L) {
    retry_after <- httr2::resp_header(resp, "Retry-After")
    if (!is.null(retry_after)) {
      val <- suppressWarnings(as.numeric(retry_after))
      if (!is.na(val)) return(val)
    }
    return(5)
  }
  NA
}

#' Extract error details from an API error response body
#'
#' Passed as the `body` callback to `httr2::req_error()`. Parses the nested
#' Pincho error format and returns a character vector for httr2 to include
#' in the error message.
#'
#' @param resp An httr2 response object.
#' @return Character vector of error details, or `NULL`.
#' @noRd
pincho_error_body <- function(resp) {
  body <- tryCatch(
    httr2::resp_body_json(resp),
    error = function(e) NULL
  )

  if (is.null(body) || is.null(body$error)) {
    return(NULL)
  }

  msg <- body$error$message %||% "Unknown error"
  parts <- msg
  if (!is.null(body$error$code)) {
    parts <- c(parts, paste0("Code: ", body$error$code))
  }
  if (!is.null(body$error$param)) {
    parts <- c(parts, paste0("Parameter: ", body$error$param))
  }
  parts
}

#' Parse rate limit headers from an API response
#'
#' @param resp An httr2 response object.
#' @return A list with `limit`, `remaining`, and `reset` fields, or `NULL`
#'   if headers are not present.
#' @noRd
parse_rate_limit <- function(resp) {
  limit <- httr2::resp_header(resp, "RateLimit-Limit")
  remaining <- httr2::resp_header(resp, "RateLimit-Remaining")
  reset <- httr2::resp_header(resp, "RateLimit-Reset")

  if (is.null(limit) && is.null(remaining) && is.null(reset)) {
    return(NULL)
  }

  list(
    limit = if (!is.null(limit)) as.integer(limit) else NA_integer_,
    remaining = if (!is.null(remaining)) as.integer(remaining) else NA_integer_,
    reset = if (!is.null(reset)) {
      as.POSIXct(as.numeric(reset), origin = "1970-01-01", tz = "UTC")
    } else {
      NA
    }
  )
}
