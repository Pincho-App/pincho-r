#' @keywords internal
"_PACKAGE"

## usethis namespace: start
## usethis namespace: end
NULL

#' pincho: Official Client for the Pincho Push Notification API
#'
#' @description
#' Send push notifications from R to your mobile devices via the Pincho API.
#' Supports standard and AI-powered notifications, automatic retries with
#' exponential backoff, rate limit handling, tag normalization, and AES-128-CBC
#' end-to-end encryption.
#'
#' @section Main functions:
#' * [pincho()] — Create a Pincho client
#' * [PinchoClient] — R6 client class (use `$send()` and `$notifai()`)
#'
#' @section Error handling:
#' All errors inherit from `pincho_error` and can be caught with [tryCatch()]:
#' * `pincho_auth_error` — Invalid or missing token (401, 403)
#' * `pincho_validation_error` — Bad request parameters (400, 404)
#' * `pincho_rate_limit_error` — Rate limit exceeded (429)
#' * `pincho_server_error` — Server-side failure (5xx)
#' * `pincho_network_error` — Connection or timeout failure
#'
#' @name pincho-package
#' @aliases pincho-package
NULL
