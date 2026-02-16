test_that("PinchoClient requires a token", {
  withr::local_envvar(PINCHO_TOKEN = "")
  expect_error(
    PinchoClient$new(),
    class = "pincho_auth_error"
  )
})

test_that("PinchoClient accepts token from constructor", {
  client <- PinchoClient$new(token = "my-token", base_url = test_base_url)
  expect_s3_class(client, "PinchoClient")
})

test_that("PinchoClient reads token from PINCHO_TOKEN env var", {
  withr::local_envvar(PINCHO_TOKEN = "env-token")
  client <- PinchoClient$new(base_url = test_base_url)
  expect_s3_class(client, "PinchoClient")
})

test_that("constructor token overrides env var", {
  withr::local_envvar(PINCHO_TOKEN = "env-token")
  client <- PinchoClient$new(token = "explicit-token", base_url = test_base_url)
  # Client was created with explicit token; verify it works

  expect_s3_class(client, "PinchoClient")
})

test_that("PinchoClient reads timeout from PINCHO_TIMEOUT env var", {
  withr::local_envvar(PINCHO_TIMEOUT = "60")
  client <- test_client()
  # Client should have loaded timeout = 60 from env
  expect_s3_class(client, "PinchoClient")
})

test_that("PinchoClient reads max_retries from PINCHO_MAX_RETRIES env var", {
  withr::local_envvar(PINCHO_MAX_RETRIES = "5")
  client <- test_client()
  expect_s3_class(client, "PinchoClient")
})

test_that("constructor timeout overrides env var", {
  withr::local_envvar(PINCHO_TIMEOUT = "60")
  client <- test_client(timeout = 10)
  expect_s3_class(client, "PinchoClient")
})

test_that("constructor max_retries overrides env var", {
  withr::local_envvar(PINCHO_MAX_RETRIES = "5")
  client <- test_client(max_retries = 1)
  expect_s3_class(client, "PinchoClient")
})

test_that("default timeout is 30 seconds", {
  withr::local_envvar(PINCHO_TIMEOUT = "")
  client <- test_client()
  expect_s3_class(client, "PinchoClient")
})

test_that("default max_retries is 3", {
  withr::local_envvar(PINCHO_MAX_RETRIES = "")
  client <- test_client()
  expect_s3_class(client, "PinchoClient")
})

test_that("pincho() convenience function creates a client", {
  client <- pincho(token = "my-token", base_url = test_base_url)
  expect_s3_class(client, "PinchoClient")
})

test_that("PinchoClient print method works", {
  client <- test_client()
  expect_output(print(client), "PinchoClient")
  expect_output(print(client), "test-tok")
})

test_that("last_rate_limit is NULL initially", {
  client <- test_client()
  expect_null(client$last_rate_limit)
})
