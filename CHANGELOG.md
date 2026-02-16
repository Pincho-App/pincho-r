# Changelog

## 1.0.0 (2025-XX-XX)

Initial release.

### Added

- `PinchoClient` R6 class with `send()` and `notifai()` methods
- `pincho()` convenience constructor
- Automatic retry with exponential backoff (httr2)
- Rate limit handling with `Retry-After` header support
- Tag normalization (lowercase, dedup, strip invalid chars)
- AES-128-CBC encryption matching mobile app
- Custom error conditions: `pincho_auth_error`, `pincho_validation_error`,
  `pincho_rate_limit_error`, `pincho_server_error`, `pincho_network_error`
- `is_retryable()` helper for error classification
- `normalize_tags()` exported for standalone use
- Rate limit tracking via `client$last_rate_limit`
- Environment variable configuration (`PINCHO_TOKEN`, `PINCHO_TIMEOUT`,
  `PINCHO_MAX_RETRIES`)
