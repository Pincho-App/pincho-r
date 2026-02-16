#' Derive AES-128 encryption key from password
#'
#' Uses SHA1-based key derivation matching the Pincho mobile app:
#' SHA1 hash -> lowercase hex -> first 32 characters -> decode to 16 bytes.
#'
#' @param password Character string password.
#' @return Raw vector of 16 bytes (AES-128 key).
#' @noRd
pincho_derive_key <- function(password) {
  sha1_raw <- openssl::sha1(charToRaw(password))
  sha1_hex <- tolower(paste0(as.character(sha1_raw), collapse = ""))
  key_hex <- substr(sha1_hex, 1L, 32L)
  as.raw(strtoi(substring(key_hex, seq(1L, 31L, 2L), seq(2L, 32L, 2L)), 16L))
}

#' Generate a random initialization vector
#'
#' @return A list with two elements:
#'   - `raw`: Raw vector of 16 random bytes
#'   - `hex`: Character string of 32 hex characters
#' @noRd
pincho_generate_iv <- function() {
  iv_raw <- openssl::rand_bytes(16L)
  iv_hex <- paste0(format(iv_raw), collapse = "")
  list(raw = iv_raw, hex = iv_hex)
}

#' Encrypt a message using AES-128-CBC
#'
#' Matches the encryption implementation of all Pincho client SDKs.
#' Uses PKCS7 padding (handled by openssl) and custom Base64 encoding.
#'
#' @param plaintext Character string to encrypt.
#' @param password Character string password for key derivation.
#' @param iv Raw vector of 16 bytes to use as IV. If `NULL`, a random IV is
#'   generated.
#' @return A list with two elements:
#'   - `ciphertext`: Custom base64-encoded ciphertext
#'   - `iv_hex`: Hex string of the IV used
#' @noRd
pincho_encrypt <- function(plaintext, password, iv = NULL) {
  key <- pincho_derive_key(password)

  if (is.null(iv)) {
    iv_info <- pincho_generate_iv()
    iv_raw <- iv_info$raw
    iv_hex <- iv_info$hex
  } else {
    iv_raw <- iv
    iv_hex <- paste0(format(iv), collapse = "")
  }

  plaintext_raw <- charToRaw(plaintext)
  ciphertext_raw <- openssl::aes_cbc_encrypt(plaintext_raw, key = key, iv = iv_raw)

  list(
    ciphertext = pincho_base64_encode(ciphertext_raw),
    iv_hex = iv_hex
  )
}

#' Decrypt a message using AES-128-CBC
#'
#' @param ciphertext_b64 Custom base64-encoded ciphertext.
#' @param password Character string password for key derivation.
#' @param iv_hex Character string of 32 hex characters (the IV).
#' @return Decrypted character string.
#' @noRd
pincho_decrypt <- function(ciphertext_b64, password, iv_hex) {
  key <- pincho_derive_key(password)
  iv_raw <- as.raw(strtoi(substring(iv_hex, seq(1L, 31L, 2L), seq(2L, 32L, 2L)), 16L))
  ciphertext_raw <- pincho_base64_decode(ciphertext_b64)
  plaintext_raw <- openssl::aes_cbc_decrypt(ciphertext_raw, key = key, iv = iv_raw)
  rawToChar(plaintext_raw)
}
