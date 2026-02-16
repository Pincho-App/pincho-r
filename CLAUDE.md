# Pincho R Library

R client library for the [Pincho](https://pincho.app) push notification API. Part of the Pincho SDK family (Python, Go, JS/TS, PHP, C#, Rust, R, Shell).

## Tech Stack

- **R** (>= 4.1.0), **httr2** (HTTP + retry), **R6** (OOP), **rlang** (conditions), **openssl** (AES encryption)
- Testing: testthat 3 + webfakes (local mock HTTP servers)
- 4 runtime dependencies (Imports), CRAN-compatible structure

## Commands

```bash
# Development
Rscript -e 'devtools::load_all()'          # Load package for interactive dev
Rscript -e 'devtools::test()'              # Run all tests
Rscript -e 'devtools::check()'             # R CMD check (must pass --as-cran)
Rscript -e 'devtools::document()'          # Rebuild man/ from roxygen2 comments
Rscript -e 'covr::package_coverage()'      # Coverage report (target: 85%+)

# Single test file
Rscript -e 'testthat::test_file("tests/testthat/test-send.R")'
```

## Project Structure

```
R/
├── client.R         # R6 PinchoClient class + pincho() constructor
├── request.R        # httr2 request builder, retry callbacks, error parsing
├── errors.R         # Custom condition hierarchy (rlang::abort)
├── crypto.R         # AES-128-CBC encryption (openssl)
├── validation.R     # Tag normalization (normalize_tags)
└── utils.R          # Custom base64, compact(), version string
tests/testthat/      # Unit tests (webfakes for HTTP mocking)
tests/integration/   # Docker-based validation against live API
```

## Conventions

### Exports

Only 4 symbols are exported: `PinchoClient`, `pincho`, `normalize_tags`, `is_retryable`. Everything else is internal (`pincho:::`). Update `NAMESPACE` via roxygen2 `@export` tags, never edit NAMESPACE directly.

### Error Handling

Custom R conditions (not simple `stop()`). Hierarchy:
- `pincho_error` → base class
- `pincho_auth_error` (401/403), `pincho_validation_error` (400/404) → not retryable
- `pincho_rate_limit_error` (429), `pincho_server_error` (5xx), `pincho_network_error` → retryable

Users catch with `tryCatch(..., pincho_auth_error = function(e) ...)`. The `is_retryable()` generic works on all error types.

### Retry Logic

Delegated entirely to httr2's `req_retry()`. Custom callbacks in `request.R`:
- `pincho_is_transient()` — treats 429 and 5xx as transient
- `pincho_backoff()` — exponential: 1s, 2s, 4s, 8s (capped at 30s)
- `pincho_after()` — respects `Retry-After` header for 429

### Encryption

AES-128-CBC matching all Pincho SDKs. Key derivation: SHA1(password) → hex → first 32 chars → 16 bytes. Custom base64 alphabet: `-` `_` `.` replace `+` `/` `=`. Encrypts title, message, imageURL, actionURL. Type and tags stay plaintext.

### Config Priority

Constructor arg > env var > default. Env vars: `PINCHO_TOKEN`, `PINCHO_TIMEOUT` (default 30), `PINCHO_MAX_RETRIES` (default 3).

## Testing

- All HTTP mocked via webfakes local servers — no network calls in tests
- `setup.R` provides `test_token`, `test_base_url`, `test_client()`, `mock_response()` helpers
- Test files mirror source: `test-client.R`, `test-send.R`, `test-notifai.R`, `test-crypto.R`, `test-validation.R`
- Integration tests in `tests/integration/` run in Docker against the dev API

## Cross-SDK Consistency

This library follows the same patterns as all Pincho SDKs. When modifying behavior, check the [monorepo CLAUDE.md](../CLAUDE.md) for shared conventions (error types, tag normalization rules, encryption spec, retry logic, API endpoints).

## Documentation

- [`docs/ADVANCED.md`](docs/ADVANCED.md) — Retry, error handling, encryption details, config patterns
- [`docs/SECURITY.md`](docs/SECURITY.md) — Security policy and reporting
- [`vignettes/pincho.Rmd`](vignettes/pincho.Rmd) — "Get started" vignette
