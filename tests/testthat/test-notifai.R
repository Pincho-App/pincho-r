test_that("notifai() requires text", {
  client <- test_client()
  expect_error(client$notifai(), class = "pincho_validation_error")
})

test_that("notifai() rejects empty text", {
  client <- test_client()
  expect_error(client$notifai(text = ""), class = "pincho_validation_error")
})

test_that("notifai() succeeds with mock server", {
  mock_app <- webfakes::new_app()
  mock_app$post("/notifai", function(req, res) {
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(
      status = "success",
      message = "AI notification generated",
      notification = list(
        title = "Deploy Complete",
        message = "Version 2.1.3 deployed to production",
        type = "deployment",
        tags = list("production", "deploy"),
        actionURL = "https://example.com/deploy"
      )
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  result <- client$notifai(text = "deploy finished v2.1.3 prod")

  expect_equal(result$status, "success")
  expect_equal(result$notification$title, "Deploy Complete")
  expect_equal(result$notification$type, "deployment")
})

test_that("notifai() sends text and type in request body", {
  captured_body <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/notifai", function(req, res) {
    captured_body <<- req$json
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(
      status = "success",
      message = "Generated",
      notification = list(title = "Test", message = "Test")
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$notifai(text = "deploy finished", type = "deployment")

  expect_equal(captured_body$text, "deploy finished")
  expect_equal(captured_body$type, "deployment")
})

test_that("notifai() omits type when not provided", {
  captured_body <- NULL

  mock_app <- webfakes::new_app()
  mock_app$post("/notifai", function(req, res) {
    captured_body <<- req$json
    res$set_status(200L)
    res$set_type("application/json")
    res$send_json(list(
      status = "success",
      message = "Generated",
      notification = list(title = "Test", message = "Test")
    ))
  })
  server <- webfakes::local_app_process(mock_app, .local_envir = parent.frame())

  client <- PinchoClient$new(
    token = test_token,
    base_url = server$url(),
    max_retries = 0
  )

  client$notifai(text = "something happened")

  expect_true("text" %in% names(captured_body))
  expect_false("type" %in% names(captured_body))
})

test_that("notifai() handles auth error", {
  mock_app <- webfakes::new_app()
  mock_app$post("/notifai", function(req, res) {
    res$set_status(403L)
    res$set_type("application/json")
    res$send_json(list(
      status = "error",
      error = list(
        type = "authentication_error",
        message = "Forbidden"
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
    client$notifai(text = "test"),
    class = "pincho_auth_error"
  )
})
