# Advanced Documentation

## Rate Limit Monitoring

After every request, rate limit information is available:

```r
client$send(title = "Alert", message = "Test")

rl <- client$last_rate_limit
if (!is.null(rl)) {
  cat(sprintf("Requests remaining: %d/%d\n", rl$remaining, rl$limit))
  cat(sprintf("Resets at: %s\n", format(rl$reset)))
}
```

The rate limit info contains:
- `limit` — Maximum requests allowed in the window
- `remaining` — Requests remaining in the current window
- `reset` — POSIXct timestamp when the window resets

## Retry Behavior

The library uses httr2's built-in retry mechanism with Pincho-specific configuration:

| Error Type | Retried? | Backoff |
|-----------|----------|---------|
| 429 (Rate Limit) | Yes | Retry-After header, or 5s default |
| 5xx (Server Error) | Yes | Exponential: 1s, 2s, 4s, 8s (max 30s) |
| Network/Timeout | Yes | Exponential: 1s, 2s, 4s, 8s (max 30s) |
| 401/403 (Auth) | No | — |
| 400/404 (Validation) | No | — |

Default: 3 retries (4 total attempts). Configure with `max_retries` parameter or `PINCHO_MAX_RETRIES` environment variable. Set to 0 to disable.

## Error Handling Patterns

All errors inherit from `pincho_error`. Catch specific types with `tryCatch()`:

```r
tryCatch(
  client$send(title = "Test", message = "Hello"),

  # Specific error types (most specific first)
  pincho_auth_error = function(e) {
    message("Authentication failed: ", conditionMessage(e))
  },
  pincho_rate_limit_error = function(e) {
    message("Rate limited. Retry after: ", e$retry_after, " seconds")
  },
  pincho_validation_error = function(e) {
    message("Bad request: ", conditionMessage(e))
    if (!is.null(e$param)) message("Parameter: ", e$param)
  },
  pincho_server_error = function(e) {
    message("Server error (status ", e$status_code, ")")
  },
  pincho_network_error = function(e) {
    message("Network error: ", conditionMessage(e))
  },

  # Catch-all for any Pincho error
  pincho_error = function(e) {
    message("Pincho error: ", conditionMessage(e))
  }
)
```

Use `is_retryable()` to check if an error would be retried:

```r
tryCatch(
  client$send(title = "Test"),
  pincho_error = function(e) {
    if (is_retryable(e)) {
      message("Transient error, would be retried")
    } else {
      message("Permanent error, fix the request")
    }
  }
)
```

## Encryption

AES-128-CBC encryption matching the Pincho mobile app:

```r
client$send(
  title = "Secure Title",
  message = "Sensitive content",
  type = "security",
  encryption_password = "shared-password"
)
```

**What gets encrypted:** title, message, imageURL, actionURL
**What stays visible:** type, tags (needed for server-side filtering/routing)

The encryption password must match the password configured in the Pincho mobile app settings for the notification type.

## Configuration

Configuration priority: constructor argument > environment variable > default.

| Parameter | Constructor | Env Var | Default |
|-----------|-------------|---------|---------|
| Token | `token` | `PINCHO_TOKEN` | (required) |
| Timeout | `timeout` | `PINCHO_TIMEOUT` | 30 seconds |
| Max retries | `max_retries` | `PINCHO_MAX_RETRIES` | 3 |
| Base URL | `base_url` | — | `https://api.pincho.app` |

Set environment variables in your `.Renviron` file:

```
PINCHO_TOKEN=your-token-here
PINCHO_TIMEOUT=30
PINCHO_MAX_RETRIES=3
```

## Tag Normalization

Tags are automatically normalized before sending:

```r
# Input:  c("PRODUCTION", "  Release  ", "PRODUCTION", "deploy@v2")
# Output: c("production", "release", "deployv2")
```

Rules:
1. Convert to lowercase
2. Trim whitespace
3. Strip invalid characters (keep `[a-z0-9_-]`)
4. Remove duplicates
5. Filter empty tags
6. Truncate to 50 characters each
7. Keep at most 10 tags

Use `normalize_tags()` directly if needed:

```r
normalize_tags(c("PROD", "staging", "PROD"))
#> [1] "prod" "staging"
```
