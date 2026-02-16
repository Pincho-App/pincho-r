test_that("normalize_tags returns NULL for NULL input", {
  expect_null(normalize_tags(NULL))
})

test_that("normalize_tags returns NULL for empty vector", {
  expect_null(normalize_tags(character(0)))
})

test_that("normalize_tags converts to lowercase", {
  expect_equal(normalize_tags("PRODUCTION"), "production")
  expect_equal(normalize_tags(c("PROD", "STAGING")), c("prod", "staging"))
})

test_that("normalize_tags trims whitespace", {
  expect_equal(normalize_tags("  release  "), "release")
  expect_equal(normalize_tags(c("  prod  ", "  staging  ")), c("prod", "staging"))
})

test_that("normalize_tags strips invalid characters", {
  expect_equal(normalize_tags("valid-tag"), "valid-tag")
  expect_equal(normalize_tags("under_score"), "under_score")
  expect_equal(normalize_tags("invalid@tag"), "invalidtag")
  expect_equal(normalize_tags("spaces here"), "spaceshere")
  expect_equal(normalize_tags("special!@#$%chars"), "specialchars")
})

test_that("normalize_tags removes duplicates (case-insensitive)", {
  expect_equal(normalize_tags(c("PROD", "prod")), "prod")
  expect_equal(
    normalize_tags(c("Production", "PRODUCTION", "production")),
    "production"
  )
})

test_that("normalize_tags keeps first occurrence when deduplicating", {
  # After lowercasing, "PROD" -> "prod" and "prod" -> "prod"
  # First occurrence kept
  result <- normalize_tags(c("PROD", "staging", "prod"))
  expect_equal(result, c("prod", "staging"))
})

test_that("normalize_tags filters empty strings", {
  expect_null(normalize_tags(c("", "  ", "")))
  expect_equal(normalize_tags(c("valid", "", "  ")), "valid")
})

test_that("normalize_tags returns NULL when all tags are invalid", {
  expect_null(normalize_tags(c("@#$", "!!", "   ")))
})

test_that("normalize_tags truncates to 50 characters", {
  long_tag <- paste(rep("a", 60), collapse = "")
  result <- normalize_tags(long_tag)
  expect_equal(nchar(result), 50L)
})

test_that("normalize_tags limits to 10 tags", {
  tags <- paste0("tag", seq_len(15))
  result <- normalize_tags(tags)
  expect_length(result, 10L)
})

test_that("normalize_tags handles mixed valid and invalid tags", {
  result <- normalize_tags(c(
    "PRODUCTION", "  release  ", "PRODUCTION",
    "deploy@v2", "  staging  ", "@#$"
  ))
  expect_equal(result, c("production", "release", "deployv2", "staging"))
})

test_that("normalize_tags preserves hyphens and underscores", {
  expect_equal(normalize_tags("my-tag"), "my-tag")
  expect_equal(normalize_tags("my_tag"), "my_tag")
  expect_equal(normalize_tags("my-tag_v2"), "my-tag_v2")
})

test_that("normalize_tags handles numeric tags", {
  expect_equal(normalize_tags("123"), "123")
  expect_equal(normalize_tags(c("v1", "v2")), c("v1", "v2"))
})

test_that("normalize_tags handles single tag", {
  expect_equal(normalize_tags("prod"), "prod")
})

test_that("normalize_tags coerces non-character to character", {
  expect_equal(normalize_tags(123), "123")
})

test_that("normalize_tags handles tags with only invalid chars becoming empty", {
  result <- normalize_tags(c("valid", "!!!", "also-valid"))
  expect_equal(result, c("valid", "also-valid"))
})

test_that("normalize_tags combines all rules correctly", {
  result <- normalize_tags(c(
    "  PRODUCTION  ",    # -> "production"
    "Release@v2.1",      # -> "releasev21"
    "production",        # duplicate of "production"
    "  DEPLOY  ",        # -> "deploy"
    "@#$",               # -> "" (filtered)
    "ci-pipeline_main"   # -> "ci-pipeline_main"
  ))
  expect_equal(result, c("production", "releasev21", "deploy", "ci-pipeline_main"))
})
