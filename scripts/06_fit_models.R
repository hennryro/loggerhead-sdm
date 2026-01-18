# ==============================================================================
# 06_fit_models.R
# ==============================================================================
# Purpose: Fit species distribution models using presence and background points
#
# Inputs:  data/processed/occurrences_cleaned.rds - Presence points
#          data/processed/background_points.rds - Background points
#          data/processed/env_current.tif - Environmental variables
# Outputs: outputs/models/ - Fitted model objects
#
# Notes:   - Fits Random Forest and MaxEnt models
#          - Uses dplyr::select explicitly to avoid terra conflict
#          - MaxEnt requires Java and rJava package
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(terra)
library(raster)  # Needed for MaxEnt compatibility
library(sf)
library(tidyverse)
library(dismo)
library(randomForest)
library(here)

# IMPORTANT: Fix select() conflict between dplyr and terra
select <- dplyr::select

# Source utility functions
source(here::here("R", "utils.R"))

# Set seed for reproducibility
set.seed(42)

# Create output directory
create_dir_if_missing("outputs/models")

# ==============================================================================
# Load Data
# ==============================================================================

message("Loading occurrence and background data...")

if (!file.exists(here("data/processed", "occurrences_cleaned.rds"))) {
  stop("Cleaned occurrence data not found. Please run 02_clean_occurrences.R first.")
}

if (!file.exists(here("data/processed", "background_points.rds"))) {
  stop("Background points not found. Please run 05_generate_background.R first.")
}

if (!file.exists(here("data/processed", "env_current.tif"))) {
  stop("Environmental raster not found. Please run 04_prepare_environmental.R first.")
}

presence_data <- readRDS(here("data/processed", "occurrences_cleaned.rds"))
background_data <- readRDS(here("data/processed", "background_points.rds"))
env_stack <- rast(here("data/processed", "env_current.tif"))

message(paste("Loaded", nrow(presence_data), "presence points"))
message(paste("Loaded", nrow(background_data), "background points"))
message(paste("Environmental stack has", nlyr(env_stack), "layers"))

# ==============================================================================
# Prepare Data for Modeling
# ==============================================================================

message("\nPreparing modeling data...")

# Create data frames with coordinates and presence/absence indicator
presence_subset <- data.frame(
  longitude = presence_data$longitude,
  latitude = presence_data$latitude,
  pa = 1
)

background_subset <- data.frame(
  longitude = background_data$longitude,
  latitude = background_data$latitude,
  pa = 0
)

# Combine into single dataframe
all_points <- bind_rows(presence_subset, background_subset)

message(paste("Combined dataset:", nrow(all_points), "points"))
message(paste("  Presence:", sum(all_points$pa == 1)))
message(paste("  Background:", sum(all_points$pa == 0)))

# ==============================================================================
# Extract Environmental Values
# ==============================================================================

message("\nExtracting environmental values at point locations...")

env_values <- terra::extract(
  env_stack,
  all_points[, c("longitude", "latitude")],
  ID = FALSE
)

# Combine with point data
model_data <- cbind(all_points, env_values)

# Remove rows with NA values
n_before <- nrow(model_data)
model_data <- model_data |> drop_na()
n_removed <- n_before - nrow(model_data)

if (n_removed > 0) {
  message(paste("Removed", n_removed, "points with NA environmental values"))
}

message(paste("Final modeling dataset:", nrow(model_data), "points"))

# ==============================================================================
# Split into Training and Testing Sets
# ==============================================================================

train_prop <- 0.7

message(paste("\nSplitting data:", train_prop * 100, "% training,",
              (1 - train_prop) * 100, "% testing"))

train_idx <- sample(1:nrow(model_data), size = floor(train_prop * nrow(model_data)))

train_data <- model_data[train_idx, ]
test_data <- model_data[-train_idx, ]

message(paste("Training set:", nrow(train_data), "points"))
message(paste("  Presence:", sum(train_data$pa == 1)))
message(paste("  Background:", sum(train_data$pa == 0)))
message(paste("Testing set:", nrow(test_data), "points"))
message(paste("  Presence:", sum(test_data$pa == 1)))
message(paste("  Background:", sum(test_data$pa == 0)))

# Get environmental variable names
env_vars <- names(env_values)

message("\nEnvironmental variables:")
print(env_vars)

# ==============================================================================
# Fit Random Forest Model
# ==============================================================================

message("\n=== Fitting Random Forest Model ===")

train_x <- train_data[, env_vars]
train_y <- as.factor(train_data$pa)

message("Fitting Random Forest (500 trees)...")

rf_model <- randomForest(
  x = train_x,
  y = train_y,
  ntree = 500,
  importance = TRUE
)

saveRDS(rf_model, here("outputs/models", "rf_model.rds"))
message("Random Forest model saved to: outputs/models/rf_model.rds")

# Print variable importance
message("\nVariable Importance (Mean Decrease Gini):")
print(importance(rf_model)[, "MeanDecreaseGini", drop = FALSE])

# ==============================================================================
# Fit MaxEnt Model
# ==============================================================================

message("\n=== Fitting MaxEnt Model ===")

# Check if MaxEnt is available
maxent_available <- tryCatch({
  dismo::maxent()
  TRUE
}, error = function(e) {
  FALSE
})

if (!maxent_available) {
  message("WARNING: MaxEnt not available.")
  message("To enable MaxEnt:")
  message("  1. Install Java: https://adoptium.net/temurin/releases/")
  message("  2. Set JAVA_HOME in .Renviron")
  message("  3. Install rJava: install.packages('rJava')")
  message("  4. Download maxent.jar from: https://biodiversityinformatics.amnh.org/open_source/maxent/")
  message("  5. Place maxent.jar in:", file.path(system.file(package = "dismo"), "java"))
  message("\nSkipping MaxEnt, continuing with Random Forest only...")

} else {
  message("MaxEnt is available. Fitting model...")

  # MaxEnt requires raster package format, not terra
  env_stack_raster <- raster::stack(env_stack)

  # Prepare presence and background coordinates
  train_presence <- train_data |>
    filter(pa == 1) |>
    select(longitude, latitude)

  train_background <- train_data |>
    filter(pa == 0) |>
    select(longitude, latitude)

  message(paste("MaxEnt training: ", nrow(train_presence), "presence,",
                nrow(train_background), "background points"))

  # Fit MaxEnt
  maxent_model <- maxent(
    x = env_stack_raster,
    p = as.matrix(train_presence),
    a = as.matrix(train_background)
  )

  saveRDS(maxent_model, here("outputs/models", "maxent_model.rds"))
  message("MaxEnt model saved to: outputs/models/maxent_model.rds")
}

# ==============================================================================
# Save Training and Testing Data
# ==============================================================================

saveRDS(train_data, here("outputs/models", "train_data.rds"))
saveRDS(test_data, here("outputs/models", "test_data.rds"))

message("\nTraining and testing data saved")

# ==============================================================================
# Model Summary
# ==============================================================================

message("\n=== Model Summary ===")
message("Random Forest:")
message(paste("  Trees:", rf_model$ntree))
message(paste("  Variables per split:", rf_model$mtry))
message(paste("  OOB error rate:", round(mean(rf_model$err.rate[, "OOB"]) * 100, 2), "%"))

message("\nScript 06 complete! Next: Run 07_evaluate_models.R")
