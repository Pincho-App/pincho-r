# Encryption example — AES-128-CBC encrypted notifications
#
# Encrypts title, message, imageURL, and actionURL.
# Type and tags remain unencrypted for server-side filtering.

library(pincho)

client <- pincho()

# Send encrypted notification
client$send(
  title = "Security Alert",
  message = "Credential rotation complete for prod-db-primary",
  type = "security",
  tags = c("production", "database"),
  encryption_password = "your-shared-password"
)

cat("Encrypted notification sent.\n")
cat("The password must match the one configured in the Pincho app.\n")
