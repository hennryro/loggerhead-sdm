# ==============================================================================
# 08_project_future.R
# ==============================================================================
# Purpose: Project habitat suitability onto current and future climate scenarios
#
# Inputs:  outputs/models/rf_model.rds - Fitted Random Forest model
#          data/environmental/worldclim_*.tif - Climate rasters
# Outputs: outputs/pred_*.tif - Prediction rasters
#
# Notes:   Uses Random Forest for projections. Variable names must be
#          standardized across all climate rasters before projecting.
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(terra)
library(randomForest)
library(tidyverse)
library(here)

# ==============================================================================
# Load Model
# ==============================================================================

message("Loading Random Forest model...")

if (!file.exists(here("outputs/models", "rf_model.rds"))) {
  stop("Random Forest model not found. Please run 06_fit_models.R first.")
}

rf_model <- readRDS(here("outputs/models", "rf_model.rds"))

message("Model loaded successfully")

# ==============================================================================
# Load and Standardize Climate Rasters
# ==============================================================================

message("\nLoading climate rasters...")

# Check for required files
required_files <- c(
  "worldclim_current.tif",
  "worldclim_ssp245_2050.tif",
  "worldclim_ssp585_2050.tif"
)

for (f in required_files) {
  if (!file.exists(here("data/environmental", f))) {
    stop(paste("Missing climate file:", f, "\nPlease run 03_download_climate.R"))
  }
}

# Load raw climate rasters
current_raw <- rast(here("data/environmental", "worldclim_current.tif"))
ssp245_2050_raw <- rast(here("data/environmental", "worldclim_ssp245_2050.tif"))
ssp585_2050_raw <- rast(here("data/environmental", "worldclim_ssp585_2050.tif"))

message(paste("Current climate layers:", nlyr(current_raw)))
message(paste("SSP245 2050 layers:", nlyr(ssp245_2050_raw)))
message(paste("SSP585 2050 layers:", nlyr(ssp585_2050_raw)))

# ==============================================================================
# Standardize Variable Names
# ==============================================================================

message("\nStandardizing variable names...")

# All rasters should have 19 bioclimatic layers
# Standardize names to bio_1 through bio_19
standard_names <- paste0("bio_", 1:19)

names(current_raw) <- standard_names
names(ssp245_2050_raw) <- standard_names
names(ssp585_2050_raw) <- standard_names

# Select variables used in model training
# These should match what was used in 04_prepare_environmental.R
selected_vars <- c("bio_1", "bio_5", "bio_6", "bio_12", "bio_13", "bio_14")

message(paste("Using variables:", paste(selected_vars, collapse = ", ")))

env_current <- current_raw[[selected_vars]]
env_ssp245_2050 <- ssp245_2050_raw[[selected_vars]]
env_ssp585_2050 <- ssp585_2050_raw[[selected_vars]]

# Verify names match
message("\nVerifying variable names match:")
message(paste("  Current:", paste(names(env_current), collapse = ", ")))
message(paste("  SSP245:", paste(names(env_ssp245_2050), collapse = ", ")))
message(paste("  SSP585:", paste(names(env_ssp585_2050), collapse = ", ")))

# ==============================================================================
# Optional: Load 2070 Projections
# ==============================================================================

# Check for optional 2070 files
has_2070 <- file.exists(here("data/environmental", "worldclim_ssp245_2070.tif")) &
  file.exists(here("data/environmental", "worldclim_ssp585_2070.tif"))

if (has_2070) {
  message("\nLoading 2070 climate projections...")
  ssp245_2070_raw <- rast(here("data/environmental", "worldclim_ssp245_2070.tif"))
  ssp585_2070_raw <- rast(here("data/environmental", "worldclim_ssp585_2070.tif"))

  names(ssp245_2070_raw) <- standard_names
  names(ssp585_2070_raw) <- standard_names

  env_ssp245_2070 <- ssp245_2070_raw[[selected_vars]]
  env_ssp585_2070 <- ssp585_2070_raw[[selected_vars]]
} else {
  message("\n2070 climate files not found - skipping 2070 projections")
}

# ==============================================================================
# Project Current Suitability
# ==============================================================================

message("\n=== Projecting Habitat Suitability ===")

message("\nProjecting current suitability...")
pred_current <- predict(env_current, rf_model, type = "prob", index = 2, na.rm = TRUE)
writeRaster(pred_current, here("outputs", "pred_current_rf.tif"), overwrite = TRUE)
message("  Saved: outputs/pred_current_rf.tif")

# ==============================================================================
# Project Future Suitability - 2050
# ==============================================================================

message("\nProjecting SSP245 2050...")
pred_ssp245_2050 <- predict(env_ssp245_2050, rf_model, type = "prob", index = 2, na.rm = TRUE)
writeRaster(pred_ssp245_2050, here("outputs", "pred_ssp245_2050_rf.tif"), overwrite = TRUE)
message("  Saved: outputs/pred_ssp245_2050_rf.tif")

message("\nProjecting SSP585 2050...")
pred_ssp585_2050 <- predict(env_ssp585_2050, rf_model, type = "prob", index = 2, na.rm = TRUE)
writeRaster(pred_ssp585_2050, here("outputs", "pred_ssp585_2050_rf.tif"), overwrite = TRUE)
message("  Saved: outputs/pred_ssp585_2050_rf.tif")

# ==============================================================================
# Project Future Suitability - 2070 (if available)
# ==============================================================================

if (has_2070) {
  message("\nProjecting SSP245 2070...")
  pred_ssp245_2070 <- predict(env_ssp245_2070, rf_model, type = "prob", index = 2, na.rm = TRUE)
  writeRaster(pred_ssp245_2070, here("outputs", "pred_ssp245_2070_rf.tif"), overwrite = TRUE)
  message("  Saved: outputs/pred_ssp245_2070_rf.tif")

  message("\nProjecting SSP585 2070...")
  pred_ssp585_2070 <- predict(env_ssp585_2070, rf_model, type = "prob", index = 2, na.rm = TRUE)
  writeRaster(pred_ssp585_2070, here("outputs", "pred_ssp585_2070_rf.tif"), overwrite = TRUE)
  message("  Saved: outputs/pred_ssp585_2070_rf.tif")
}

# ==============================================================================
# Summary Statistics
# ==============================================================================

message("\n=== Projection Summary ===")

summarize_raster <- function(r, name) {
  vals <- values(r, na.rm = TRUE)
  message(paste0(name, ":"))
  message(paste("  Mean suitability:", round(mean(vals), 4)))
  message(paste("  Max suitability:", round(max(vals), 4)))
  message(paste("  Cells > 0.5:", sum(vals > 0.5)))
}

summarize_raster(pred_current, "Current")
summarize_raster(pred_ssp245_2050, "SSP245 2050")
summarize_raster(pred_ssp585_2050, "SSP585 2050")

if (has_2070) {
  summarize_raster(pred_ssp245_2070, "SSP245 2070")
  summarize_raster(pred_ssp585_2070, "SSP585 2070")
}

# ==============================================================================
# List Output Files
# ==============================================================================

message("\n=== Output Files ===")
output_files <- list.files(here("outputs"), pattern = "pred_.*\\.tif$")
for (f in output_files) {
  message(paste(" ", f))
}

message("\nScript 08 complete! Next: Run 09_visualize_results.R")
