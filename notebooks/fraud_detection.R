# =============================================================================
# Credit Card Fraud Detection - R Project
# Algorithms: Decision Tree, Logistic Regression, ANN, Gradient Boosting
# Dataset: Card Transactions (Class: 0 = Genuine, 1 = Fraudulent)
# =============================================================================

# Install packages if needed (uncomment to run once)
# install.packages(c("readr", "dplyr", "rpart", "rpart.plot", "nnet", "gbm", "caret", "pROC", "ggplot2"))

library(readr)
library(dplyr)
library(rpart)
library(rpart.plot)
library(nnet)
library(gbm)
library(caret)
library(pROC)
library(ggplot2)

# Set seed for reproducibility
set.seed(42)

# Use a sample for faster run? Set to FALSE to use full dataset (slower).
USE_SAMPLE <- TRUE
SAMPLE_SIZE <- 35000   # stratified sample size when USE_SAMPLE is TRUE

# -----------------------------------------------------------------------------
# 1. Load and explore data
# -----------------------------------------------------------------------------
# Support running from project root or from notebooks/
data_path <- "data/creditcard.csv"
if (!file.exists(data_path)) data_path <- file.path("..", "data", "creditcard.csv")
if (!file.exists(data_path)) stop("Could not find data/creditcard.csv. Set working directory to project root or notebooks/.")
df <- read_csv(data_path, show_col_types = FALSE)

# Ensure Class is factor (0 = Genuine, 1 = Fraud)
df$Class <- factor(df$Class, levels = c(0, 1), labels = c("Genuine", "Fraud"))

# Optional: use a stratified sample for faster training (keeps all frauds)
if (USE_SAMPLE && nrow(df) > SAMPLE_SIZE) {
  fraud_idx <- which(df$Class == "Fraud")
  genuine_idx <- which(df$Class == "Genuine")
  n_keep <- min(length(genuine_idx), SAMPLE_SIZE - length(fraud_idx))
  df <- bind_rows(
    df[fraud_idx, ],
    df[sample(genuine_idx, n_keep), ]
  )
  df <- df[sample(nrow(df)), ]  # shuffle
  cat("Using stratified sample:", nrow(df), "rows (all frauds +", n_keep, "genuine)\n\n")
}

cat("Dataset dimensions:", dim(df)[1], "rows,", dim(df)[2], "columns\n")
cat("Class distribution:\n")
print(table(df$Class))
cat("\nProportion of fraud:", round(mean(df$Class == "Fraud"), 4), "\n\n")

# Summary of key variables
cat("Summary - Amount:\n")
print(summary(df$Amount))
cat("\nMissing values:", sum(is.na(df)), "\n\n")

# -----------------------------------------------------------------------------
# 2. Train/Test split (stratified by Class)
# -----------------------------------------------------------------------------
train_idx <- createDataPartition(df$Class, p = 0.75, list = FALSE)
train_data <- df[train_idx, ]
test_data  <- df[-train_idx, ]

# Features: all except Time (optional to drop) and Class
feature_cols <- setdiff(names(df), c("Class", "Time"))
X_train <- train_data[, feature_cols]
y_train <- train_data$Class
X_test  <- test_data[, feature_cols]
y_test  <- test_data$Class

# Scale features for ANN and better convergence (optional for tree/glm/gbm)
scale_params <- preProcess(X_train, method = c("center", "scale"))
X_train_scaled <- predict(scale_params, X_train)
X_test_scaled  <- predict(scale_params, X_test)

# Add Class back for models that need formula
train_scaled <- cbind(X_train_scaled, Class = y_train)
test_scaled  <- cbind(X_test_scaled,  Class = y_test)

# For nnet we need numeric outcome (0/1)
y_train_num <- as.integer(y_train == "Fraud")
y_test_num  <- as.integer(y_test == "Fraud")

# -----------------------------------------------------------------------------
# 3. Helper: Evaluate and store metrics
# -----------------------------------------------------------------------------
evaluate_model <- function(pred_class, pred_prob, actual, model_name) {
  actual_factor <- factor(actual, levels = c("Genuine", "Fraud"))
  cm <- confusionMatrix(factor(pred_class, levels = c("Genuine", "Fraud")), actual_factor, positive = "Fraud")
  auc <- NA
  if (!is.null(pred_prob) && length(unique(actual)) > 1) {
    roc_obj <- roc(as.integer(actual_factor == "Fraud"), pred_prob, quiet = TRUE)
    auc <- as.numeric(auc(roc_obj))
  }
  list(
    name = model_name,
    accuracy = as.numeric(cm$overall["Accuracy"]),
    sensitivity = as.numeric(cm$byClass["Sensitivity"]),
    specificity = as.numeric(cm$byClass["Specificity"]),
    precision   = as.numeric(cm$byClass["Pos Pred Value"]),
    F1         = as.numeric(cm$byClass["F1"]),
    AUC        = auc,
    cm         = cm
  )
}

results <- list()

# -----------------------------------------------------------------------------
# 4. Model 1: Decision Tree
# -----------------------------------------------------------------------------
cat("Training Decision Tree...\n")
formula_tree <- as.formula(paste("Class ~", paste(feature_cols, collapse = " + ")))
tree_model <- rpart(formula_tree, data = train_data, method = "class", 
                    control = rpart.control(cp = 0.001, minsplit = 20))

tree_pred <- predict(tree_model, newdata = test_data, type = "class")
tree_prob <- predict(tree_model, newdata = test_data, type = "prob")[, "Fraud"]
results$DecisionTree <- evaluate_model(tree_pred, tree_prob, y_test, "Decision Tree")

# -----------------------------------------------------------------------------
# 5. Model 2: Logistic Regression
# -----------------------------------------------------------------------------
cat("Training Logistic Regression...\n")
formula_glm <- as.formula(paste("Class ~", paste(feature_cols, collapse = " + ")))
glm_model <- glm(formula_glm, data = train_data, family = binomial)

glm_prob <- predict(glm_model, newdata = test_data, type = "response")
glm_pred <- ifelse(glm_prob > 0.5, "Fraud", "Genuine")
results$LogisticRegression <- evaluate_model(glm_pred, glm_prob, y_test, "Logistic Regression")

# -----------------------------------------------------------------------------
# 6. Model 3: Artificial Neural Network
# -----------------------------------------------------------------------------
cat("Training Artificial Neural Network...\n")
# nnet needs numeric target; use scaled data
train_nnet <- cbind(X_train_scaled, Class = y_train_num)
formula_nnet <- as.formula(paste("Class ~", paste(feature_cols, collapse = " + ")))

# Single hidden layer, size 10, decay for regularization
ann_model <- nnet(formula_nnet, data = train_nnet, size = 10, decay = 1e-2,
                  maxit = 200, trace = FALSE)

ann_prob <- predict(ann_model, newdata = X_test_scaled, type = "raw")
ann_pred <- ifelse(ann_prob > 0.5, "Fraud", "Genuine")
results$ANN <- evaluate_model(ann_pred, c(ann_prob), y_test, "Artificial Neural Network")

# -----------------------------------------------------------------------------
# 7. Model 4: Gradient Boosting Classifier
# -----------------------------------------------------------------------------
cat("Training Gradient Boosting Classifier...\n")
# gbm needs numeric 0/1 response
train_gbm <- train_data
train_gbm$Class_num <- as.integer(train_data$Class == "Fraud")
formula_gbm <- as.formula(paste("Class_num ~", paste(feature_cols, collapse = " + ")))

gbm_model <- gbm(formula_gbm, data = train_gbm, distribution = "bernoulli",
                 n.trees = 150, interaction.depth = 4, shrinkage = 0.1,
                 n.minobsinnode = 20, verbose = FALSE)

gbm_prob <- predict(gbm_model, newdata = test_data, n.trees = 150, type = "response")
gbm_pred <- ifelse(gbm_prob > 0.5, "Fraud", "Genuine")
results$GradientBoosting <- evaluate_model(gbm_pred, gbm_prob, y_test, "Gradient Boosting")

# -----------------------------------------------------------------------------
# 8. Model comparison
# -----------------------------------------------------------------------------
cat("\n========== MODEL COMPARISON ==========\n\n")

comparison <- do.call(rbind, lapply(results, function(r) {
  data.frame(
    Model = r$name,
    Accuracy    = round(r$accuracy, 4),
    Sensitivity = round(r$sensitivity, 4),
    Specificity = round(r$specificity, 4),
    Precision   = round(r$precision, 4),
    F1          = round(r$F1, 4),
    AUC         = round(if (is.na(r$AUC)) NA else r$AUC, 4)
  )
}))
print(comparison)

# Confusion matrices
cat("\n--- Confusion Matrices ---\n")
for (i in seq_along(results)) {
  cat("\n", results[[i]]$name, ":\n")
  print(results[[i]]$cm$table)
}

# -----------------------------------------------------------------------------
# 9. Optional: Plot Decision Tree
# -----------------------------------------------------------------------------
# rpart.plot(tree_model, type = 2, extra = 104, fallen.leaves = FALSE)

# -----------------------------------------------------------------------------
# 10. Output directory and ROC curves
# -----------------------------------------------------------------------------
out_dir <- "output"
if (!dir.exists(out_dir)) out_dir <- file.path("..", "output")
dir.create(out_dir, showWarnings = FALSE)

roc_list <- list(
  DecisionTree = roc(as.integer(y_test == "Fraud"), tree_prob, quiet = TRUE),
  LogisticReg  = roc(as.integer(y_test == "Fraud"), glm_prob, quiet = TRUE),
  ANN          = roc(as.integer(y_test == "Fraud"), c(ann_prob), quiet = TRUE),
  GBM          = roc(as.integer(y_test == "Fraud"), gbm_prob, quiet = TRUE)
)

p_roc <- ggroc(roc_list, legacy.axes = TRUE) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed") +
  labs(title = "ROC Curves - Credit Card Fraud Detection", x = "False Positive Rate", y = "True Positive Rate") +
  theme_minimal()
print(p_roc)
ggsave(file.path(out_dir, "roc_curves.png"), p_roc, width = 7, height = 5, dpi = 150)

# Save comparison table
write.csv(comparison, file.path(out_dir, "model_comparison.csv"), row.names = FALSE)

# Save models and artifacts for backend API
models_dir <- "models"
if (!dir.exists(models_dir)) models_dir <- file.path("..", "models")
dir.create(models_dir, showWarnings = FALSE)
save(tree_model, glm_model, ann_model, gbm_model, scale_params, feature_cols,
     file = file.path(models_dir, "fraud_models.RData"))
cat("Models saved to", file.path(models_dir, "fraud_models.RData"), "\n")
cat("\nDone. Model comparison saved to output/model_comparison.csv\n")
