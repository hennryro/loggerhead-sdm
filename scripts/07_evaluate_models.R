# ==============================================================================
# 07_evaluate_models.R
# ==============================================================================
# Purpose: Evaluate fitted SDM models using held-out test data
#
# Inputs:  outputs/models/rf_model.rds - Random Forest model
#          outputs/models/test_data.rds - Test dataset
#          outputs/models/train_data.rds - Training dataset
# Outputs: outputs/models/rf_evaluation.rds - Evaluation results
#
# Notes:   Evaluates Random Forest model only. MaxEnt evaluation requires
#          additional setup due to terra/raster compatibility issues.
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(terra)
library(tidyverse)
library(randomForest)
library(here)

# Fix select conflict
select <- dplyr::select

# ==============================================================================
# Load Model and Data
# ==============================================================================

message("Loading model and test data...")

if (!file.exists(here("outputs/models", "rf_model.rds"))) {
  stop("Random Forest model not found. Please run 06_fit_models.R first.")
}

if (!file.exists(here("outputs/models", "test_data.rds"))) {
  stop("Test data not found. Please run 06_fit_models.R first.")
}

rf_model <- readRDS(here("outputs/models", "rf_model.rds"))
test_data <- readRDS(here("outputs/models", "test_data.rds"))
train_data <- readRDS(here("outputs/models", "train_data.rds"))

message(paste("Test data:", nrow(test_data), "points"))
message(paste("  Presence:", sum(test_data$pa == 1)))
message(paste("  Background:", sum(test_data$pa == 0)))

# ==============================================================================
# Get Environmental Variable Names
# ==============================================================================

# Get env var names (all columns except longitude, latitude, pa)
env_vars <- names(test_data)[!names(test_data) %in% c("longitude", "latitude", "pa")]

message(paste("\nEnvironmental variables:", paste(env_vars, collapse = ", ")))

# ==============================================================================
# Random Forest Predictions
# ==============================================================================

message("\n=== Evaluating Random Forest Model ===")

# Predict probabilities on test data
test_x <- test_data[, env_vars]
rf_pred <- predict(rf_model, test_x, type = "prob")[, "1"]

# Actual values
test_actual <- test_data$pa

# ==============================================================================
# Calculate AUC (Area Under ROC Curve)
# ==============================================================================

message("\nCalculating AUC...")

# Simple AUC calculation function
calc_auc <- function(pred, actual) {
  n1 <- sum(actual == 1)
  n0 <- sum(actual == 0)
  r <- rank(pred)
  auc <- (sum(r[actual == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
  return(auc)
}

rf_auc <- calc_auc(rf_pred, test_actual)
message(paste("Random Forest AUC:", round(rf_auc, 4)))

# Interpret AUC
if (rf_auc >= 0.9) {
  message("  Interpretation: Excellent discrimination")
} else if (rf_auc >= 0.8) {
  message("  Interpretation: Good discrimination")
} else if (rf_auc >= 0.7) {
  message("  Interpretation: Fair discrimination")
} else {
  message("  Interpretation: Poor discrimination")
}

# ==============================================================================
# Confusion Matrix at 0.5 Threshold
# ==============================================================================

message("\nConfusion Matrix (threshold = 0.5):")

rf_class <- ifelse(rf_pred >= 0.5, 1, 0)
conf_matrix <- table(Predicted = rf_class, Actual = test_actual)
print(conf_matrix)

# Calculate metrics
tn <- conf_matrix[1, 1]
fp <- conf_matrix[2, 1]
fn <- conf_matrix[1, 2]
tp <- conf_matrix[2, 2]

accuracy <- (tp + tn) / sum(conf_matrix)
sensitivity <- tp / (tp + fn)  # True positive rate
specificity <- tn / (tn + fp)  # True negative rate
precision <- tp / (tp + fp)    # Positive predictive value

message(paste("\nAccuracy:", round(accuracy, 4)))
message(paste("Sensitivity (TPR):", round(sensitivity, 4)))
message(paste("Specificity (TNR):", round(specificity, 4)))
message(paste("Precision:", round(precision, 4)))

# ==============================================================================
# Variable Importance
# ==============================================================================

message("\n=== Variable Importance ===")

importance_df <- data.frame(
  variable = rownames(importance(rf_model)),
  MeanDecreaseAccuracy = importance(rf_model)[, "MeanDecreaseAccuracy"],
  MeanDecreaseGini = importance(rf_model)[, "MeanDecreaseGini"]
) |>
  arrange(desc(MeanDecreaseGini))

message("\nRanked by Mean Decrease Gini:")
print(importance_df)

# ==============================================================================
# TSS (True Skill Statistic)
# ==============================================================================

tss <- sensitivity + specificity - 1
message(paste("\nTrue Skill Statistic (TSS):", round(tss, 4)))

if (tss >= 0.6) {
  message("  Interpretation: Good model performance")
} else if (tss >= 0.4) {
  message("  Interpretation: Fair model performance")
} else {
  message("  Interpretation: Poor model performance")
}

# ==============================================================================
# Save Evaluation Results
# ==============================================================================

eval_results <- list(
  model = "Random Forest",
  auc = rf_auc,
  accuracy = accuracy,
  sensitivity = sensitivity,
  specificity = specificity,
  precision = precision,
  tss = tss,
  confusion_matrix = conf_matrix,
  variable_importance = importance_df,
  n_test = nrow(test_data),
  n_presence_test = sum(test_data$pa == 1),
  n_background_test = sum(test_data$pa == 0)
)

saveRDS(eval_results, here("outputs/models", "rf_evaluation.rds"))

message("\nEvaluation results saved to: outputs/models/rf_evaluation.rds")

# ==============================================================================
# Summary
# ==============================================================================

message("\n=== Evaluation Summary ===")
message(paste("Model: Random Forest"))
message(paste("Test samples:", nrow(test_data)))
message(paste("AUC:", round(rf_auc, 4)))
message(paste("TSS:", round(tss, 4)))
message(paste("Accuracy:", round(accuracy, 4)))
message(paste("Top variable:", importance_df$variable[1]))

message("\nScript 07 complete! Next: Run 08_project_future.R")
