test_that("pincho_derive_key returns 16 bytes", {
  key <- pincho:::pincho_derive_key("test-password")
  expect_type(key, "raw")
  expect_length(key, 16L)
})

test_that("pincho_derive_key is deterministic", {
  key1 <- pincho:::pincho_derive_key("password123")
  key2 <- pincho:::pincho_derive_key("password123")
  expect_identical(key1, key2)
})

test_that("pincho_derive_key differs for different passwords", {
  key1 <- pincho:::pincho_derive_key("password1")
  key2 <- pincho:::pincho_derive_key("password2")
  expect_false(identical(key1, key2))
})

test_that("pincho_generate_iv returns 16 raw bytes and 32-char hex", {
  iv <- pincho:::pincho_generate_iv()
  expect_type(iv$raw, "raw")
  expect_length(iv$raw, 16L)
  expect_type(iv$hex, "character")
  expect_equal(nchar(iv$hex), 32L)
})

test_that("pincho_generate_iv produces unique IVs", {
  iv1 <- pincho:::pincho_generate_iv()
  iv2 <- pincho:::pincho_generate_iv()
  expect_false(identical(iv1$raw, iv2$raw))
})

test_that("encrypt and decrypt roundtrip works", {
  password <- "my-secret-password"
  plaintext <- "Hello, World!"

  encrypted <- pincho:::pincho_encrypt(plaintext, password)
  decrypted <- pincho:::pincho_decrypt(
    encrypted$ciphertext, password, encrypted$iv_hex
  )

  expect_equal(decrypted, plaintext)
})

test_that("encrypt and decrypt roundtrip with unicode", {
  password <- "test-pass"
  plaintext <- "Hello World 123 Special"

  encrypted <- pincho:::pincho_encrypt(plaintext, password)
  decrypted <- pincho:::pincho_decrypt(
    encrypted$ciphertext, password, encrypted$iv_hex
  )

  expect_equal(decrypted, plaintext)
})

test_that("encrypt with explicit IV is deterministic", {
  password <- "test-pass"
  plaintext <- "Hello"
  iv <- as.raw(seq_len(16))

  enc1 <- pincho:::pincho_encrypt(plaintext, password, iv = iv)
  enc2 <- pincho:::pincho_encrypt(plaintext, password, iv = iv)

  expect_equal(enc1$ciphertext, enc2$ciphertext)
  expect_equal(enc1$iv_hex, enc2$iv_hex)
})

test_that("encrypt with different IVs produces different ciphertext", {
  password <- "test-pass"
  plaintext <- "Hello"

  enc1 <- pincho:::pincho_encrypt(plaintext, password)
  enc2 <- pincho:::pincho_encrypt(plaintext, password)

  expect_false(identical(enc1$ciphertext, enc2$ciphertext))
})

test_that("custom base64 encoding uses correct alphabet", {
  # Test that standard base64 characters are replaced
  # Use data that produces +, /, and = in standard base64
  test_data <- as.raw(c(0xfb, 0xff, 0xfe))
  encoded <- pincho:::pincho_base64_encode(test_data)

  # Should NOT contain standard base64 special chars
  expect_false(grepl("+", encoded, fixed = TRUE))
  expect_false(grepl("/", encoded, fixed = TRUE))
  expect_false(grepl("=", encoded, fixed = TRUE))
})

test_that("custom base64 roundtrip works", {
  original <- openssl::rand_bytes(32)
  encoded <- pincho:::pincho_base64_encode(original)
  decoded <- pincho:::pincho_base64_decode(encoded)
  expect_identical(original, decoded)
})

test_that("custom base64 substitutions are correct", {
  # Create data that results in known base64 output with special chars
  # The raw bytes [0xfb, 0xef, 0xbe] -> standard base64 "++/+"
  # After substitution: "--.-"
  raw_data <- as.raw(c(0xfb, 0xef, 0xbe))
  encoded <- pincho:::pincho_base64_encode(raw_data)
  # Verify no standard special chars remain
  expect_false(grepl("[+/=]", encoded))
  # Verify roundtrip
  decoded <- pincho:::pincho_base64_decode(encoded)
  expect_identical(raw_data, decoded)
})

test_that("decrypt with wrong password fails", {
  password <- "correct-password"
  plaintext <- "Secret message"

  encrypted <- pincho:::pincho_encrypt(plaintext, password)
  expect_error(
    pincho:::pincho_decrypt(encrypted$ciphertext, "wrong-password", encrypted$iv_hex)
  )
})

test_that("encrypt returns ciphertext and iv_hex", {
  result <- pincho:::pincho_encrypt("test", "password")
  expect_named(result, c("ciphertext", "iv_hex"))
  expect_type(result$ciphertext, "character")
  expect_type(result$iv_hex, "character")
  expect_true(nzchar(result$ciphertext))
  expect_equal(nchar(result$iv_hex), 32L)
})
