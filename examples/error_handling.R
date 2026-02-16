# Error handling example — catching specific Pincho error types

library(pincho)

client <- pincho()

# Catch specific error types
tryCatch(
  client$send(title = "Test", message = "Hello"),

  pincho_auth_error = function(e) {
    message("Authentication failed: ", conditionMessage(e))
    message("Check your PINCHO_TOKEN")
  },

  pincho_validation_error = function(e) {
    message("Validation error: ", conditionMessage(e))
    if (!is.null(e$param)) {
      message("Problem parameter: ", e$param)
    }
  },

  pincho_rate_limit_error = function(e) {
    message("Rate limited!")
    if (!is.null(e$retry_after)) {
      message("Retry after ", e$retry_after, " seconds")
    }
  },

  pincho_server_error = function(e) {
    message("Server error (retries exhausted): ", conditionMessage(e))
  },

  pincho_network_error = function(e) {
    message("Network error: ", conditionMessage(e))
  }
)

# Use is_retryable() to classify errors
tryCatch(
  client$send(title = "Test"),
  pincho_error = function(e) {
    if (is_retryable(e)) {
      message("Transient error — retries were attempted")
    } else {
      message("Permanent error — fix the request")
    }
  }
)
