test_that("send() requires a title", {
  client <- test_client()
  expect_error(client$send(), class = "pincho_validation_error")
})

test_that("send() rejects empty title", {
  client <- test_client()
  expect_error(client$send(title = ""), class = "pincho_validation_error")
})

test_that("send() succeeds with mock server", {
  # Create a local mock server
  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Notification sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  result <- client$send(title = "Test", message = "Hello")
  expect_equal(result$status, "success")
})

test_that("send() includes all parameters in request", {
  captured_body <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    captured_body <<- req$json
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$send(
    title = "Deploy",
    message = "v1.2.3 deployed",
    type = "deployment",
    tags = c("production", "backend"),
    image_url = "https://example.com/img.png",
    action_url = "https://example.com/deploy/123"
  )

  expect_equal(captured_body$title, "Deploy")
  expect_equal(captured_body$message, "v1.2.3 deployed")
  expect_equal(captured_body$type, "deployment")
  expect_equal(captured_body$tags, list("production", "backend"))
  expect_equal(captured_body$imageURL, "https://example.com/img.png")
  expect_equal(captured_body$actionURL, "https://example.com/deploy/123")
})

test_that("send() normalizes tags", {
  captured_body <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    captured_body <<- req$json
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$send(title = "Test", tags = c("PROD", "  Staging  ", "PROD"))

  expect_equal(captured_body$tags, list("prod", "staging"))
})

test_that("send() omits NULL parameters", {
  captured_body <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    captured_body <<- req$json
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$send(title = "Test")

  expect_true("title" %in% names(captured_body))
  expect_false("message" %in% names(captured_body))
  expect_false("type" %in% names(captured_body))
  expect_false("tags" %in% names(captured_body))
  expect_false("imageURL" %in% names(captured_body))
  expect_false("actionURL" %in% names(captured_body))
})

test_that("send() with encryption includes iv and encrypts fields", {
  captured_body <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    captured_body <<- req$json
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$send(
    title = "Security Alert",
    message = "Sensitive data",
    type = "security",
    encryption_password = "my-password"
  )

  # IV should be present
  expect_true("iv" %in% names(captured_body))
  expect_equal(nchar(captured_body$iv), 32L)

  # Title and message should be encrypted (not plaintext)
  expect_false(captured_body$title == "Security Alert")
  expect_false(captured_body$message == "Sensitive data")

  # Type should NOT be encrypted
  expect_equal(captured_body$type, "security")
})

test_that("send() handles 401 auth error", {
  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    res$set_status(401L)
    res$set_type("application/json")
    res$send_json(list(
      status = "error",
      error = list(
        type = "authentication_error",
        code = "invalid_token",
        message = "Invalid API token"
      )
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = "bad-token",
    base_url = server$url(),
    max_retries = 0
  )

  expect_error(
    client$send(title = "Test"),
    class = "pincho_auth_error"
  )
})

test_that("send() handles 400 validation error", {
  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    res$set_status(400L)
    res$set_type("application/json")
    res$send_json(list(
      status = "error",
      error = list(
        type = "validation_error",
        code = "missing_required_field",
        message = "Title is required",
        param = "title"
      )
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  err <- tryCatch(
    client$send(title = "Test"),
    pincho_validation_error = function(e) e
  )

  expect_s3_class(err, "pincho_validation_error")
  expect_false(is_retryable(err))
})

test_that("send() handles 429 rate limit error", {
  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    res$set_status(429L)
    res$set_header("Retry-After", "10")
    res$set_type("application/json")
    res$send_json(list(
      status = "error",
      error = list(
        type = "rate_limit_error",
        message = "Rate limit exceeded"
      )
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  err <- tryCatch(
    client$send(title = "Test"),
    pincho_rate_limit_error = function(e) e
  )

  expect_s3_class(err, "pincho_rate_limit_error")
  expect_true(is_retryable(err))
})

test_that("send() handles 500 server error", {
  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    res$set_status(500L)
    res$set_type("application/json")
    res$send_json(list(
      status = "error",
      error = list(
        type = "server_error",
        message = "Internal server error"
      )
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  err <- tryCatch(
    client$send(title = "Test"),
    pincho_server_error = function(e) e
  )

  expect_s3_class(err, "pincho_server_error")
  expect_true(is_retryable(err))
})

test_that("send() sets Authorization header", {
  captured_auth <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    captured_auth <<- req$get_header("Authorization")
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = "my-secret-token",
    base_url = server$url(),
    max_retries = 0
  )

  client$send(title = "Test")

  expect_equal(captured_auth, "Bearer my-secret-token")
})

test_that("send() stores rate limit info", {
  mock_app <- webfakes::new_app()
  mock_app$post("/send", function(req, res) {
    res$set_status(200L)
    res$set_header("RateLimit-Limit", "100")
    res$set_header("RateLimit-Remaining", "95")
    res$set_header("RateLimit-Reset", "1700000000")
    res$set_type("application/json")
    res$send_json(list(status = "success", message = "Sent"))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$send(title = "Test")

  rl <- client$last_rate_limit
  expect_false(is.null(rl))
  expect_equal(rl$limit, 100L)
  expect_equal(rl$remaining, 95L)
  expect_s3_class(rl$reset, "POSIXct")
})

test_that("is_retryable() returns NA for non-pincho errors", {
  expect_true(is.na(is_retryable(simpleError("test"))))
})

test_that("is_retryable() returns FALSE for auth errors", {
  err <- tryCatch(
    abort_pincho_auth("bad token"),
    pincho_auth_error = function(e) e
  )
  expect_false(is_retryable(err))
})

test_that("is_retryable() returns TRUE for server errors", {
  err <- tryCatch(
    abort_pincho_server("internal error"),
    pincho_server_error = function(e) e
  )
  expect_true(is_retryable(err))
})
