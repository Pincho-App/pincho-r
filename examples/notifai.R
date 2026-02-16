# NotifAI example — AI-powered notifications
#
# The NotifAI endpoint converts free-form text into structured notifications.

library(pincho)

client <- pincho()

# Let AI generate a structured notification
response <- client$notifai(
  text = "deployment finished, v2.1.3 is live on production"
)

cat("Generated notification:\n")
cat("  Title:", response$notification$title, "\n")
cat("  Message:", response$notification$message, "\n")
cat("  Type:", response$notification$type, "\n")
cat("  Tags:", paste(response$notification$tags, collapse = ", "), "\n")

# With type override
response <- client$notifai(
  text = "CI pipeline failed on main branch, 3 tests broken",
  type = "error"
)

cat("\nWith type override:\n")
cat("  Title:", response$notification$title, "\n")
cat("  Type:", response$notification$type, "\n")
