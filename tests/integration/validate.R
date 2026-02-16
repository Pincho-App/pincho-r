# Integration validation script for pincho R library
# Run this in a clean R environment to validate all functionality.

library(pincho)

cat("=== Pincho R Library Validation ===\n\n")

# Configuration
api_url <- Sys.getenv("PINCHO_BASE_URL", "https://dev-api.pincho.app")
token <- Sys.getenv("PINCHO_TOKEN")

cat(sprintf("API URL: %s\n", api_url))
cat(sprintf("Token: %s...\n\n", substr(token, 1, 4)))

# --- Test 1: Client creation ---
cat("--- Test 1: Client creation ---\n")
client <- pincho(token = token, base_url = api_url)
print(client)
cat("PASS: Client created successfully\n\n")

# --- Test 2: Basic send ---
cat("--- Test 2: Basic send ---\n")
result <- client$send(
  title = "R SDK Validation",
  message = "Basic send test from pincho-r integration validation"
)
cat(sprintf("Status: %s\n", result$status))
cat(sprintf("Message: %s\n", result$message))
stopifnot(result$status == "success")
cat("PASS: Basic send works\n\n")

# --- Test 3: Send with all parameters ---
cat("--- Test 3: Send with all parameters ---\n")
result <- client$send(
  title = "Full Params Test",
  message = "Testing all parameters from R SDK",
  type = "info",
  tags = c("r-sdk", "validation", "TEST"),
  image_url = "https://www.r-project.org/logo/Rlogo.png",
  action_url = "https://github.com/Pincho-App/pincho-r"
)
cat(sprintf("Status: %s\n", result$status))
stopifnot(result$status == "success")
cat("PASS: Full params send works\n\n")

# --- Test 4: Rate limit tracking ---
cat("--- Test 4: Rate limit tracking ---\n")
rl <- client$last_rate_limit
if (!is.null(rl)) {
  cat(sprintf("  Limit: %d\n", rl$limit))
  cat(sprintf("  Remaining: %d\n", rl$remaining))
  cat(sprintf("  Reset: %s\n", format(rl$reset)))
  cat("PASS: Rate limit info available\n\n")
} else {
  cat("INFO: No rate limit headers returned (may be expected for dev)\n\n")
}

# --- Test 5: Tag normalization ---
cat("--- Test 5: Tag normalization ---\n")
normalized <- normalize_tags(c("  PRODUCTION  ", "Release@v2.1", "production", "@#$"))
cat(sprintf("Input:  c('  PRODUCTION  ', 'Release@v2.1', 'production', '@#$')\n"))
cat(sprintf("Output: c(%s)\n", paste0("'", normalized, "'", collapse = ", ")))
stopifnot(identical(normalized, c("production", "releasev21")))
cat("PASS: Tag normalization works\n\n")

# --- Test 6: NotifAI ---
cat("--- Test 6: NotifAI ---\n")
result <- client$notifai(
  text = "R SDK validation complete, all tests passed, v1.0.0 ready",
  type = "success"
)
cat(sprintf("Status: %s\n", result$status))
cat(sprintf("Generated title: %s\n", result$notification$title))
cat(sprintf("Generated message: %s\n", result$notification$message))
cat(sprintf("Generated type: %s\n", result$notification$type))
stopifnot(result$status == "success")
cat("PASS: NotifAI works\n\n")

# --- Test 7: Encrypted send ---
cat("--- Test 7: Encrypted send ---\n")
result <- client$send(
  title = "Encrypted from R",
  message = "This message is encrypted with AES-128-CBC from the R SDK",
  type = "secure",
  encryption_password = "supersecret"
)
cat(sprintf("Status: %s\n", result$status))
stopifnot(result$status == "success")
cat("PASS: Encrypted send works\n\n")

# --- Test 8: Error handling ---
cat("--- Test 8: Error handling (auth error) ---\n")
bad_client <- pincho(token = "invalid-token-12345", base_url = api_url)
err <- tryCatch(
  bad_client$send(title = "Should fail"),
  pincho_auth_error = function(e) {
    cat(sprintf("Caught pincho_auth_error: %s\n", conditionMessage(e)))
    cat(sprintf("is_retryable: %s\n", is_retryable(e)))
    e
  },
  pincho_error = function(e) {
    cat(sprintf("Caught pincho_error: %s\n", conditionMessage(e)))
    e
  }
)
stopifnot(inherits(err, "pincho_error"))
cat("PASS: Error handling works\n\n")

# --- Test 9: Validation error ---
cat("--- Test 9: Validation error (empty title) ---\n")
err <- tryCatch(
  client$send(title = ""),
  pincho_validation_error = function(e) {
    cat(sprintf("Caught pincho_validation_error: %s\n", conditionMessage(e)))
    e
  }
)
stopifnot(inherits(err, "pincho_validation_error"))
cat("PASS: Client-side validation works\n\n")

# --- Test 10: Encryption roundtrip ---
cat("--- Test 10: Encryption roundtrip (internal) ---\n")
password <- "test-password-123"
plaintext <- "Hello from R SDK validation!"
encrypted <- pincho:::pincho_encrypt(plaintext, password)
decrypted <- pincho:::pincho_decrypt(encrypted$ciphertext, password, encrypted$iv_hex)
cat(sprintf("Plaintext:  %s\n", plaintext))
cat(sprintf("Ciphertext: %s...\n", substr(encrypted$ciphertext, 1, 30)))
cat(sprintf("IV hex:     %s\n", encrypted$iv_hex))
cat(sprintf("Decrypted:  %s\n", decrypted))
stopifnot(decrypted == plaintext)
cat("PASS: Encryption roundtrip works\n\n")

cat("=== ALL 10 TESTS PASSED ===\n")
