library(plumber)
library(caret)
library(jsonlite)
library(rpart)
library(nnet)
library(gbm)

# -----------------------------
# Load trained models
# -----------------------------
models_path <- "models/fraud_models.RData"
if (!file.exists(models_path)) models_path <- file.path("..", "models", "fraud_models.RData")
if (!file.exists(models_path)) stop("Run notebooks/fraud_detection.R first to train and save models.")
load(models_path)

# -----------------------------
# CORS filter
# -----------------------------
#* @filter cors
cors <- function(req, res) {
  res$setHeader("Access-Control-Allow-Origin", "*")
  res$setHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
  res$setHeader("Access-Control-Allow-Headers", "Content-Type")

  if (req$REQUEST_METHOD == "OPTIONS") {
    res$status <- 200
    return(list())
  }

  plumber::forward()
}

# -----------------------------
# API info
# -----------------------------
#* @get /
#* @serializer json
function() {
  list(
    name = "Credit Card Fraud Detection API",
    version = "1.0",
    endpoints = list(
      health = "/health",
      predict = "/predict"
    )
  )
}

# -----------------------------
# Health check
# -----------------------------
#* @get /health
#* @serializer json
function() {
  list(status = "ok", models_loaded = TRUE)
}

# -----------------------------
# Prediction endpoint
# -----------------------------
#* @post /predict
#* @serializer json
function(req, res) {

  # Parse JSON body
  body <- if (!is.null(req$postBody)) req$postBody else req$body
  if (is.null(body)) {
    res$status <- 400
    return(list(error = "Request body must be JSON"))
  }

  if (is.raw(body)) body <- rawToChar(body)

  transaction <- tryCatch(
    fromJSON(body, simplifyVector = TRUE),
    error = function(e) NULL
  )

  if (is.null(transaction)) {
    res$status <- 400
    return(list(error = "Invalid JSON format"))
  }

  # Required columns
  needed <- c(paste0("V", 1:28), "Amount")

  if (!all(needed %in% names(transaction))) {
    res$status <- 400
    return(list(error = "Missing fields. Required: V1–V28 and Amount"))
  }

  # Create data frame in correct order
  row_df <- as.data.frame(transaction)[, needed, drop = FALSE]

  # Convert to numeric
  for (j in seq_along(row_df)) {
    row_df[[j]] <- as.numeric(row_df[[j]])
  }

  # Scale for ANN
  row_scaled <- predict(scale_params, row_df)

  # -----------------------------
  # Individual model predictions
  # -----------------------------

  tree_prob <- predict(tree_model, newdata = row_df, type = "prob")[, "Fraud"]
  tree_pred <- ifelse(tree_prob > 0.5, "Fraud", "Genuine")

  glm_prob <- predict(glm_model, newdata = row_df, type = "response")
  glm_pred <- ifelse(glm_prob > 0.5, "Fraud", "Genuine")

  ann_prob <- as.numeric(predict(ann_model, newdata = row_scaled, type = "raw"))
  ann_pred <- ifelse(ann_prob > 0.5, "Fraud", "Genuine")

  gbm_prob <- predict(gbm_model, newdata = row_df, n.trees = 150, type = "response")
  gbm_pred <- ifelse(gbm_prob > 0.5, "Fraud", "Genuine")

  # -----------------------------
  # Ensemble prediction
  # -----------------------------
  votes <- c(tree_pred, glm_pred, ann_pred, gbm_pred)
  ensemble_pred <- ifelse(mean(votes == "Fraud") >= 0.5, "Fraud", "Genuine")

  avg_prob <- mean(c(tree_prob, glm_prob, ann_prob, gbm_prob))

  # -----------------------------
  # Return JSON
  # -----------------------------
  return(list(
    prediction = ensemble_pred,
    fraud_probability = round(avg_prob, 4),
    models = list(
      DecisionTree = list(prediction = tree_pred, probability = round(tree_prob, 4)),
      LogisticRegression = list(prediction = glm_pred, probability = round(glm_prob, 4)),
      ANN = list(prediction = ann_pred, probability = round(ann_prob, 4)),
      GradientBoosting = list(prediction = gbm_pred, probability = round(gbm_prob, 4))
    )
  ))
}
