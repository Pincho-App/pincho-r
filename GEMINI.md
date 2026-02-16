# Pincho R Library

R client library for the Pincho push notification API. One of 8 official SDKs in the Pincho ecosystem.

## General Instructions

- Follow existing code patterns in `R/` — the codebase is small and consistent.
- All public functions use roxygen2 documentation. Rebuild with `devtools::document()`.
- Never edit `NAMESPACE` directly — it is generated from `@export` roxygen2 tags.
- This package must remain CRAN-compatible. Run `devtools::check()` and ensure zero errors/warnings.
- Match behavior across all Pincho SDKs. See `../CLAUDE.md` for shared conventions (error types, retry logic, encryption spec, tag normalization).

## Technology Stack

- **Language**: R (>= 4.1.0)
- **HTTP**: httr2 (>= 1.0.0) — modern HTTP client with built-in retry, throttle, error handling
- **OOP**: R6 — reference-semantics class system for stateful API client
- **Errors**: rlang (>= 1.1.0) — custom condition classes via `rlang::abort()`
- **Encryption**: openssl — AES-128-CBC, SHA1 key derivation
- **Testing**: testthat 3rd edition + webfakes (local mock HTTP servers)
- **Distribution**: `remotes::install_github("Pincho-App/pincho-r")`

## Architecture

```
R/
├── client.R         # R6 PinchoClient class + pincho() convenience constructor
├── request.R        # httr2 request builder, retry callbacks, error body parser
├── errors.R         # Custom condition hierarchy (5 error types + base)
├── crypto.R         # AES-128-CBC encrypt/decrypt, custom base64 codec
├── validation.R     # Tag normalization (exported)
├── utils.R          # Internal helpers (base64, compact, version)
└── pincho-package.R # Package-level roxygen2 docs
tests/
├── testthat/        # Unit tests (webfakes mock servers, no network)
│   └── setup.R      # Shared test helpers and constants
└── integration/     # Docker-based validation against live API
```

**Key design decisions:**
- R6 class (`PinchoClient`) holds state (token, config, last rate limit info)
- `pincho()` is the exported convenience constructor
- httr2's `req_retry()` handles all retry logic via custom callbacks in `request.R`
- Error conditions use R's condition system — users catch with `tryCatch(..., pincho_auth_error = function(e) ...)`
- Only 4 exports: `PinchoClient`, `pincho`, `normalize_tags`, `is_retryable`

## Coding Style

- Use `snake_case` for all functions and variables
- R6 methods use `$method()` convention
- Prefix internal (non-exported) functions with `pincho_` (e.g., `pincho_encrypt`, `pincho_derive_key`)
- Use `rlang::abort()` for errors, never bare `stop()`
- Use the pipe `|>` (base R pipe, not magrittr `%>%`)
- httr2 request chains: `request() |> req_headers() |> req_retry() |> req_perform()`
- Keep Imports minimal — currently 4 packages (httr2, R6, rlang, openssl)

## Development Commands

```bash
# Load package for interactive development
Rscript -e 'devtools::load_all()'

# Run all tests
Rscript -e 'devtools::test()'

# Run a single test file
Rscript -e 'testthat::test_file("tests/testthat/test-send.R")'

# Full R CMD check (must pass with zero errors/warnings)
Rscript -e 'devtools::check()'

# Rebuild documentation from roxygen2 comments
Rscript -e 'devtools::document()'

# Check test coverage (target: 85%+)
Rscript -e 'covr::package_coverage()'
```

## Testing Requirements

- **Framework**: testthat 3rd edition (`Config/testthat/edition: 3` in DESCRIPTION)
- **HTTP mocking**: webfakes local mock servers — no real network calls in unit tests
- **Coverage target**: 85%+ enforced in CI
- **Test files mirror source**: `test-client.R`, `test-send.R`, `test-notifai.R`, `test-crypto.R`, `test-validation.R`
- **Helpers in `setup.R`**: `test_token`, `test_base_url`, `test_client()`, `mock_response()`
- **Integration tests**: `tests/integration/` with Dockerfile for clean-room validation against live dev API

## Non-Negotiables

- **CRAN compatibility**: `R CMD check --as-cran` must pass with zero errors and zero warnings.
- **No network in unit tests**: All HTTP interactions mocked via webfakes.
- **Cross-SDK consistency**: Error types, tag normalization rules, encryption algorithm, retry backoff, and API payload format must match all other Pincho SDKs. Check `../CLAUDE.md` before changing behavior.
- **Encryption spec**: AES-128-CBC, SHA1 key derivation (`SHA1(password) → hex → first 32 chars → 16 raw bytes`), custom base64 (`-` `_` `.` instead of `+` `/` `=`). This is dictated by the mobile app's decryption — do not change.
- **Config priority**: Constructor arg > environment variable (`PINCHO_TOKEN`, `PINCHO_TIMEOUT`, `PINCHO_MAX_RETRIES`) > hardcoded default.
- **Minimal dependencies**: Do not add new Imports without strong justification. The 4-package footprint (httr2, R6, rlang, openssl) is intentional.

## Documentation

- [`docs/ADVANCED.md`](docs/ADVANCED.md) — Retry behavior, error handling patterns, encryption details
- [`docs/SECURITY.md`](docs/SECURITY.md) — Security policy
- [`vignettes/pincho.Rmd`](vignettes/pincho.Rmd) — "Get started" vignette
- [`README.md`](README.md) — Installation, quick start, feature overview
