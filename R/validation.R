#' Normalize tags for the Pincho API
#'
#' Applies consistent normalization rules matching all Pincho client SDKs:
#' lowercase, trim whitespace, strip invalid characters, remove duplicates,
#' and enforce limits.
#'
#' @param tags Character vector of tags, or `NULL`.
#' @return Normalized character vector of tags, or `NULL` if no valid tags
#'   remain.
#'
#' @details
#' Normalization steps:
#' 1. Convert to lowercase
#' 2. Trim leading/trailing whitespace
#' 3. Strip invalid characters (keep only `[a-z0-9_-]`)
#' 4. Remove empty strings
#' 5. Remove duplicates (case-insensitive, keeps first occurrence)
#' 6. Truncate each tag to 50 characters
#' 7. Keep at most 10 tags
#'
#' @examples
#' normalize_tags(c("PRODUCTION", "  Release  ", "PRODUCTION"))
#' # Returns: c("production", "release")
#'
#' normalize_tags(c("valid-tag", "invalid@tag", "another_one"))
#' # Returns: c("valid-tag", "invalidtag", "another_one")
#'
#' normalize_tags(NULL)
#' # Returns: NULL
#'
#' @export
normalize_tags <- function(tags) {
  if (is.null(tags) || length(tags) == 0L) {
    return(NULL)
  }

  # Coerce to character
  tags <- as.character(tags)

  # Lowercase
  tags <- tolower(tags)

  # Trim whitespace
  tags <- trimws(tags)

  # Strip invalid characters (keep only a-z, 0-9, hyphen, underscore)
  tags <- gsub("[^a-z0-9_-]", "", tags)

  # Remove empty strings
  tags <- tags[nzchar(tags)]

  if (length(tags) == 0L) {
    return(NULL)
  }

  # Remove duplicates (keeps first occurrence)
  tags <- tags[!duplicated(tags)]

  # Truncate each tag to 50 characters
  tags <- substr(tags, 1L, 50L)

  # Keep at most 10 tags
  if (length(tags) > 10L) {
    tags <- tags[seq_len(10L)]
  }

  tags
}
