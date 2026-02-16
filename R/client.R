#' Pincho API Client
#'
#' @description
#' R6 class for sending push notifications via the Pincho API.
#' Handles authentication, retries, rate limiting, tag normalization,
#' and optional AES-128-CBC encryption.
#'
#' @details
#' Configuration is loaded from constructor arguments, then environment
#' variables, then defaults:
#'
#' | Parameter | Env var | Default |
#' |-----------|---------|---------|
#' | `token` | `PINCHO_TOKEN` | (required) |
#' | `timeout` | `PINCHO_TIMEOUT` | 30 |
#' | `max_retries` | `PINCHO_MAX_RETRIES` | 3 |
#'
#' @examples
#' \dontrun{
#' client <- pincho(token = "your-token")
#' client$send(title = "Build Complete", message = "All tests passed!")
#' client$notifai(text = "deploy finished v2.1.3 prod")
#' }
#'
#' @export
PinchoClient <- R6::R6Class(
  "PinchoClient",
  public = list(

    #' @description Create a new Pincho client.
    #'
    #' @param token API token. If `NULL`, reads from the `PINCHO_TOKEN`
    #'   environment variable.
    #' @param timeout Request timeout in seconds. If `NULL`, reads from
    #'   `PINCHO_TIMEOUT` (default: 30).
    #' @param max_retries Maximum retry attempts for transient errors. If
    #'   `NULL`, reads from `PINCHO_MAX_RETRIES` (default: 3).
    #' @param base_url API base URL. Override for testing only.
    initialize = function(token = NULL,
                          timeout = NULL,
                          max_retries = NULL,
                          base_url = NULL) {
      # Token: arg > env > error
      private$.token <- token %||% Sys.getenv("PINCHO_TOKEN", unset = "")
      if (!nzchar(private$.token)) {
        abort_pincho_auth(c(
          "No Pincho API token provided.",
          i = "Supply via the `token` argument or set the {.envvar PINCHO_TOKEN} environment variable.",
          i = "Get your token at {.url https://pincho.app/help}."
        ))
      }

      # Timeout: arg > env > 30
      private$.timeout <- timeout %||% {
        val <- Sys.getenv("PINCHO_TIMEOUT", unset = "")
        if (nzchar(val)) as.numeric(val) else 30
      }

      # Max retries: arg > env > 3
      private$.max_retries <- max_retries %||% {
        val <- Sys.getenv("PINCHO_MAX_RETRIES", unset = "")
        if (nzchar(val)) as.integer(val) else 3L
      }

      private$.base_url <- base_url %||% "https://api.pincho.app"
      private$.last_rate_limit <- NULL
    },

    #' @description Send a push notification.
    #'
    #' @param title Notification title (required). Max 256 characters.
    #' @param message Notification body. Max 4096 characters.
    #' @param type Notification type for filtering (e.g., "info", "warning",
    #'   "error", "success", "deployment").
    #' @param tags Character vector of tags for routing. Automatically
    #'   normalized (lowercased, trimmed, deduplicated). Max 10 tags, 50 chars
    #'   each.
    #' @param image_url URL of an image to display with the notification.
    #' @param action_url URL to open when the notification is tapped.
    #' @param encryption_password If provided, encrypts the title, message,
    #'   image_url, and action_url using AES-128-CBC. The type and tags remain
    #'   unencrypted for server-side filtering.
    #' @return A list with `status` and `message` fields.
    send = function(title,
                    message = NULL,
                    type = NULL,
                    tags = NULL,
                    image_url = NULL,
                    action_url = NULL,
                    encryption_password = NULL) {
      if (missing(title) || !nzchar(title)) {
        abort_pincho_validation("Title is required.", param = "title")
      }

      # Normalize tags
      tags <- normalize_tags(tags)

      # Build request body
      body <- compact(list(
        title = title,
        message = message,
        type = type,
        tags = tags,
        imageURL = image_url,
        actionURL = action_url
      ))

      # Encrypt if password provided
      if (!is.null(encryption_password) && nzchar(encryption_password)) {
        iv_info <- pincho_generate_iv()

        if (!is.null(body$title)) {
          body$title <- pincho_encrypt(body$title, encryption_password,
                                       iv = iv_info$raw)$ciphertext
        }
        if (!is.null(body$message)) {
          body$message <- pincho_encrypt(body$message, encryption_password,
                                         iv = iv_info$raw)$ciphertext
        }
        if (!is.null(body$imageURL)) {
          body$imageURL <- pincho_encrypt(body$imageURL, encryption_password,
                                          iv = iv_info$raw)$ciphertext
        }
        if (!is.null(body$actionURL)) {
          body$actionURL <- pincho_encrypt(body$actionURL, encryption_password,
                                           iv = iv_info$raw)$ciphertext
        }

        body$iv <- iv_info$hex
      }

      private$perform_request("/send", body)
    },

    #' @description Send an AI-powered notification.
    #'
    #' Converts free-form text into a structured notification using AI.
    #' The API generates an appropriate title, message, type, and tags.
    #'
    #' @param text Free-form text describing the notification (required).
    #' @param type Optional type override for the generated notification.
    #' @return A list with `status`, `message`, and `notification` fields.
    #'   The `notification` field contains `title`, `message`, `type`, `tags`,
    #'   and `actionURL`.
    notifai = function(text, type = NULL) {
      if (missing(text) || !nzchar(text)) {
        abort_pincho_validation("Text is required.", param = "text")
      }

      body <- compact(list(
        text = text,
        type = type
      ))

      private$perform_request("/notifai", body)
    },

    #' @description Print method for the client.
    #' @param ... Ignored.
    print = function(...) {
      token_preview <- substr(private$.token, 1L, 8L)
      cat(
        sprintf("<PinchoClient>\n"),
        sprintf("  Token: %s...\n", token_preview),
        sprintf("  Timeout: %ss\n", private$.timeout),
        sprintf("  Max retries: %s\n", private$.max_retries),
        sprintf("  Base URL: %s\n", private$.base_url),
        sep = ""
      )
      invisible(self)
    }
  ),

  active = list(
    #' @field last_rate_limit Rate limit information from the most recent
    #'   request. A list with `limit`, `remaining`, and `reset` fields, or
    #'   `NULL` if no request has been made.
    last_rate_limit = function() private$.last_rate_limit
  ),

  private = list(
    .token = NULL,
    .timeout = NULL,
    .max_retries = NULL,
    .base_url = NULL,
    .last_rate_limit = NULL,

    perform_request = function(path, body) {
      req <- pincho_base_request(
        token = private$.token,
        base_url = private$.base_url,
        timeout = private$.timeout,
        max_retries = private$.max_retries,
        path = path
      ) |>
        httr2::req_body_json(body)

      resp <- tryCatch(
        httr2::req_perform(req),
        httr2_http = function(e) handle_httr2_error(e, call = rlang::caller_env(3)),
        error = function(e) {
          if (inherits(e, "pincho_error")) {
            rlang::cnd_signal(e)
          }
          abort_pincho_network(
            conditionMessage(e),
            parent = e,
            call = rlang::caller_env(3)
          )
        }
      )

      # Store rate limit info
      private$.last_rate_limit <- parse_rate_limit(resp)

      httr2::resp_body_json(resp)
    }
  )
)

#' Create a Pincho client
#'
#' Convenience function to create a [PinchoClient] instance.
#'
#' @inheritParams PinchoClient
#' @return A [PinchoClient] object.
#'
#' @examples
#' \dontrun{
#' # Token from PINCHO_TOKEN env var
#' client <- pincho()
#'
#' # Explicit token
#' client <- pincho(token = "your-token")
#'
#' # Custom configuration
#' client <- pincho(token = "your-token", timeout = 60, max_retries = 5)
#' }
#'
#' @export
pincho <- function(token = NULL, timeout = NULL, max_retries = NULL,
                   base_url = NULL) {
  PinchoClient$new(
    token = token,
    timeout = timeout,
    max_retries = max_retries,
    base_url = base_url
  )
}
