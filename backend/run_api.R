# Run the Fraud Detection API (start from project root)
# Usage: Rscript backend/run_api.R

if (!requireNamespace("plumber", quietly = TRUE)) install.packages("plumber", repos = "https://cloud.r-project.org")
if (!requireNamespace("jsonlite", quietly = TRUE)) install.packages("jsonlite", repos = "https://cloud.r-project.org")

# Ensure we're in project root when running from backend/
if (basename(getwd()) == "backend") setwd("..")
pr <- plumber::pr("backend/plumber.R")
message("Starting API at http://127.0.0.1:8000")
plumber::pr_run(pr, host = "0.0.0.0", port = 8000)
