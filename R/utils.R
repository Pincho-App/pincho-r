#' Custom Base64 encoding for Pincho encryption
#'
#' Uses a URL-safe alphabet matching the mobile app:
#' `+` -> `-`, `/` -> `.`, `=` -> `_`
#'
#' @param raw_data Raw vector to encode.
#' @return Character string with custom base64 encoding.
#' @noRd
pincho_base64_encode <- function(raw_data) {
  encoded <- openssl::base64_encode(raw_data)
  encoded <- gsub("+", "-", encoded, fixed = TRUE)
  encoded <- gsub("/", ".", encoded, fixed = TRUE)
  encoded <- gsub("=", "_", encoded, fixed = TRUE)
  encoded
}

#' Custom Base64 decoding for Pincho encryption
#'
#' Reverses the custom alphabet back to standard base64 before decoding.
#'
#' @param encoded_string Character string with custom base64 encoding.
#' @return Raw vector of decoded bytes.
#' @noRd
pincho_base64_decode <- function(encoded_string) {
  standard <- gsub("-", "+", encoded_string, fixed = TRUE)
  standard <- gsub("\\.", "/", standard)
  standard <- gsub("_", "=", standard, fixed = TRUE)
  openssl::base64_decode(standard)
}

#' Remove NULL elements from a list
#'
#' @param x A list.
#' @return The list with NULL elements removed.
#' @noRd
compact <- function(x) {
  x[!vapply(x, is.null, logical(1))]
}

#' Get the package version string
#'
#' @return Character string of the package version.
#' @noRd
package_version_string <- function() {
  as.character(utils::packageVersion("pincho"))
}
