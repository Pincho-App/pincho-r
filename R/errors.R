#' Raise a Pincho error
#'
#' @param message Error message (character vector; first element is the
#'   headline, subsequent elements are displayed as bullet points).
#' @param class Character vector of additional subclasses.
#' @param ... Additional data to attach to the condition.
#' @param call The calling environment for the error (default: caller's caller).
#' @noRd
abort_pincho <- function(message, class = character(), ..., call = rlang::caller_env()) {
  rlang::abort(
    message,
    class = c(class, "pincho_error"),
    ...,
    call = call
  )
}

#' Raise an authentication error (401, 403)
#'
#' @param message Error message.
#' @param status_code HTTP status code.
#' @param call The calling environment.
#' @noRd
abort_pincho_auth <- function(message, status_code = NULL, call = rlang::caller_env()) {
  abort_pincho(
    message,
    class = "pincho_auth_error",
    status_code = status_code,
    is_retryable = FALSE,
    call = call
  )
}

#' Raise a validation error (400, 404)
#'
#' @param message Error message.
#' @param status_code HTTP status code.
#' @param param The parameter that caused the error.
#' @param call The calling environment.
#' @noRd
abort_pincho_validation <- function(message, status_code = NULL, param = NULL,
                                    call = rlang::caller_env()) {
  abort_pincho(
    message,
    class = "pincho_validation_error",
    status_code = status_code,
    param = param,
    is_retryable = FALSE,
    call = call
  )
}

#' Raise a rate limit error (429)
#'
#' @param message Error message.
#' @param status_code HTTP status code.
#' @param retry_after Seconds until rate limit resets.
#' @param call The calling environment.
#' @noRd
abort_pincho_rate_limit <- function(message, status_code = 429L,
                                    retry_after = NULL,
                                    call = rlang::caller_env()) {
  abort_pincho(
    message,
    class = "pincho_rate_limit_error",
    status_code = status_code,
    retry_after = retry_after,
    is_retryable = TRUE,
    call = call
  )
}

#' Raise a server error (5xx)
#'
#' @param message Error message.
#' @param status_code HTTP status code.
#' @param call The calling environment.
#' @noRd
abort_pincho_server <- function(message, status_code = NULL,
                                call = rlang::caller_env()) {
  abort_pincho(
    message,
    class = "pincho_server_error",
    status_code = status_code,
    is_retryable = TRUE,
    call = call
  )
}

#' Raise a network error (connection failure, timeout)
#'
#' @param message Error message.
#' @param parent The original error condition.
#' @param call The calling environment.
#' @noRd
abort_pincho_network <- function(message, parent = NULL,
                                 call = rlang::caller_env()) {
  abort_pincho(
    message,
    class = "pincho_network_error",
    parent = parent,
    is_retryable = TRUE,
    call = call
  )
}

#' Check if a Pincho error is retryable
#'
#' @param error A condition object (typically caught via `tryCatch()`).
#' @return `TRUE` if the error is retryable, `FALSE` otherwise, `NA` if not a
#'   Pincho error.
#' @export
is_retryable <- function(error) {
  if (!inherits(error, "pincho_error")) return(NA)
  isTRUE(error$is_retryable)
}

#' Map an httr2 HTTP error to a Pincho error condition
#'
#' Called after httr2 retries are exhausted to raise the appropriate
#' Pincho-specific error condition.
#'
#' @param error An httr2 error condition.
#' @param call The calling environment.
#' @noRd
handle_httr2_error <- function(error, call = rlang::caller_env()) {
  # Network/connection errors (no response object)
  if (!inherits(error, "httr2_http") || is.null(error$resp)) {
    abort_pincho_network(
      conditionMessage(error),
      parent = error,
      call = call
    )
  }

  resp <- error$resp
  status <- httr2::resp_status(resp)

  # Parse error body for details
  error_msg <- tryCatch({
    body <- httr2::resp_body_json(resp)
    if (!is.null(body$error$message)) {
      msg <- body$error$message
      if (!is.null(body$error$code)) {
        msg <- paste0(msg, " [", body$error$code, "]")
      }
      if (!is.null(body$error$param)) {
        msg <- paste0(msg, " (parameter: ", body$error$param, ")")
      }
      msg
    } else {
      paste("HTTP", status)
    }
  }, error = function(e) {
    paste("HTTP", status)
  })

  param <- tryCatch(
    httr2::resp_body_json(resp)$error$param,
    error = function(e) NULL
  )

  if (status %in% c(401L, 403L)) {
    abort_pincho_auth(error_msg, status_code = status, call = call)
  } else if (status %in% c(400L, 404L)) {
    abort_pincho_validation(error_msg, status_code = status, param = param,
                            call = call)
  } else if (status == 429L) {
    retry_after <- tryCatch(
      as.integer(httr2::resp_header(resp, "Retry-After")),
      error = function(e) NULL,
      warning = function(w) NULL
    )
    abort_pincho_rate_limit(error_msg, status_code = status,
                            retry_after = retry_after, call = call)
  } else if (status >= 500L) {
    abort_pincho_server(error_msg, status_code = status, call = call)
  } else {
    abort_pincho(error_msg, status_code = status, call = call)
  }
}
