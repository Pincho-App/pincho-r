# Basic Pincho notification example
#
# Prerequisites:
#   1. Install: remotes::install_github("Pincho-App/pincho-r")
#   2. Set PINCHO_TOKEN environment variable (or pass token directly)

library(pincho)

# Create client (reads PINCHO_TOKEN from environment)
client <- pincho()

# Simple notification
client$send(
  title = "Build Complete",
  message = "All tests passed!"
)

# Notification with all parameters
client$send(
  title = "Deploy Complete",
  message = "Version 1.2.3 deployed to production",
  type = "deployment",
  tags = c("production", "backend"),
  image_url = "https://example.com/success.png",
  action_url = "https://example.com/deploy/123"
)

# Check rate limit after request
if (!is.null(client$last_rate_limit)) {
  cat(sprintf(
    "Rate limit: %d/%d remaining\n",
    client$last_rate_limit$remaining,
    client$last_rate_limit$limit
  ))
}
