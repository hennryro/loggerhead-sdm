# ==============================================================================
# 04_prepare_environmental.R
# ==============================================================================
# Purpose: Prepare environmental rasters for SDM by cropping to study extent,
#          selecting relevant variables, and stacking them
#
# Inputs:  data/environmental/worldclim_*.tif - Climate raster files
# Outputs: data/processed/env_current.tif - Processed current climate stack
#          data/processed/env_ssp245_2050.tif - Future climate stacks
#          data/processed/env_ssp245_2070.tif
#          data/processed/env_ssp585_2050.tif
#          data/processed/env_ssp585_2070.tif
#
# Notes:   - Crops to study extent (default: Atlantic basin, adjust as needed)
#          - Handles NA values and masking
#          - Selects relevant bioclimatic variables for nesting habitat
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(terra)
library(sf)
library(here)

# Source utility functions
source(here::here("R", "utils.R"))

# Create output directory if it doesn't exist
create_dir_if_missing("data/processed")

# ==============================================================================
# Define Study Extent
# ==============================================================================

# TODO: Adjust this extent based on your research question
# Loggerhead nesting occurs in multiple ocean basins:
#   - Atlantic: US East Coast, Caribbean, Brazil, West Africa, Mediterranean
#   - Pacific: Japan, Australia, Pacific Islands
#   - Indian Ocean: Various locations

# Default: Atlantic basin (can expand to global if needed)
# Format: c(xmin, xmax, ymin, ymax)
study_extent <- c(
  xmin = -100,  # Western boundary (Caribbean/West Atlantic)
  xmax = 50,    # Eastern boundary (Mediterranean/East Atlantic)
  ymin = -40,   # Southern boundary (South Atlantic)
  ymax = 50     # Northern boundary (North Atlantic/Mediterranean)
)

# Alternative: Global extent (uncomment if needed)
# study_extent <- c(xmin = -180, xmax = 180, ymin = -60, ymax = 60)

# Create extent object
extent_obj <- terra::ext(study_extent)

message("Study extent defined:")
message(paste("  Longitude:", study_extent["xmin"], "to", study_extent["xmax"]))
message(paste("  Latitude:", study_extent["ymin"], "to", study_extent["ymax"]))

# ==============================================================================
# Select Bioclimatic Variables
# ==============================================================================

# TODO: Select variables relevant to loggerhead nesting
# Common choices for nesting habitat:
#   - Temperature: BIO1 (annual mean), BIO5 (max temp), BIO6 (min temp)
#   - Precipitation: BIO12 (annual), BIO14 (driest month)
#   - Seasonality: BIO4 (temp seasonality), BIO15 (precip seasonality)

# For this example, we'll use a subset of commonly used variables
# You can adjust this based on your research question and model performance
selected_vars <- c(
  1,   # BIO1: Annual Mean Temperature
  5,   # BIO5: Max Temperature of Warmest Month
  6,   # BIO6: Min Temperature of Coldest Month
  12,  # BIO12: Annual Precipitation
  14,  # BIO14: Precipitation of Driest Month
  15   # BIO15: Precipitation Seasonality
)

message("\nSelected bioclimatic variables:")
message(paste("  BIO", selected_vars, collapse = ", "))

# ==============================================================================
# Helper Function: Process Climate Stack
# ==============================================================================

process_climate_stack <- function(input_file, output_file, extent_obj, var_indices) {
  # Load raster stack
  message(paste("Loading:", input_file))
  clim_stack <- rast(input_file)
  
  # Select variables
  clim_selected <- clim_stack[[var_indices]]
  
  # Crop to study extent
  message("Cropping to study extent...")
  clim_cropped <- crop(clim_selected, extent_obj)
  
  # Check for NA values
  # Some coastal areas may have NA values in climate data
  # We'll mask these out
  message("Checking for NA values...")
  na_count <- sum(is.na(values(clim_cropped)))
  if (na_count > 0) {
    message(paste("  Found", na_count, "NA values - will be masked"))
    # Create mask: cells with any NA across all layers are masked
    na_mask <- any(is.na(clim_cropped))
    clim_cropped <- mask(clim_cropped, na_mask, maskvalue = TRUE)
  }
  
  # Save processed stack
  message(paste("Saving:", output_file))
  writeRaster(
    clim_cropped,
    filename = output_file,
    overwrite = TRUE,
    filetype = "GTiff",
    gdal = c("COMPRESS=LZW", "PREDICTOR=2")  # Compression to save space
  )
  
  message(paste("  Dimensions:", nrow(clim_cropped), "x", ncol(clim_cropped)))
  message(paste("  Layers:", nlyr(clim_cropped)))
  
  return(clim_cropped)
}

# ==============================================================================
# Process Current Climate
# ==============================================================================

message("\n=== Processing Current Climate ===")

if (!file.exists("data/environmental/worldclim_current.tif")) {
  stop("Current climate file not found. Please run 03_download_climate.R first.")
}

env_current <- process_climate_stack(
  input_file = "data/environmental/worldclim_current.tif",
  output_file = "data/processed/env_current.tif",
  extent_obj = extent_obj,
  var_indices = selected_vars
)

# ==============================================================================
# Process Future Climate Scenarios
# ==============================================================================

scenarios <- c("ssp245", "ssp585")
years <- c(2050, 2070)

for (scenario in scenarios) {
  for (year in years) {
    message(paste("\n=== Processing Future Climate:", scenario, year, "==="))
    
    input_file <- paste0("data/environmental/worldclim_", scenario, "_", year, ".tif")
    output_file <- paste0("data/processed/env_", scenario, "_", year, ".tif")
    
    if (!file.exists(input_file)) {
      warning(paste("Future climate file not found:", input_file))
      next
    }
    
    env_future <- process_climate_stack(
      input_file = input_file,
      output_file = output_file,
      extent_obj = extent_obj,
      var_indices = selected_vars
    )
  }
}

# ==============================================================================
# Verify All Stacks Have Same Extent and Resolution
# ==============================================================================

message("\n=== Verifying Stack Compatibility ===")

# Check that all stacks have matching extents and resolutions
# This is critical for model projection

stacks_to_check <- c(
  "data/processed/env_current.tif",
  "data/processed/env_ssp245_2050.tif",
  "data/processed/env_ssp245_2070.tif",
  "data/processed/env_ssp585_2050.tif",
  "data/processed/env_ssp585_2070.tif"
)

# Load all stacks
all_stacks <- list()
for (stack_file in stacks_to_check) {
  if (file.exists(stack_file)) {
    all_stacks[[basename(stack_file)]] <- rast(stack_file)
  }
}

# Compare extents and resolutions
if (length(all_stacks) > 1) {
  ref_stack <- all_stacks[[1]]
  ref_ext <- ext(ref_stack)
  ref_res <- res(ref_stack)
  
  message("Reference stack:", names(all_stacks)[1])
  message(paste("  Extent:", paste(ref_ext[], collapse = ", ")))
  message(paste("  Resolution:", paste(ref_res, collapse = ", ")))
  
  for (i in 2:length(all_stacks)) {
    stack_name <- names(all_stacks)[i]
    stack_ext <- ext(all_stacks[[i]])
    stack_res <- res(all_stacks[[i]])
    
    if (!all.equal(ref_ext[], stack_ext[]) || !all.equal(ref_res, stack_res)) {
      warning(paste("Stack", stack_name, "has different extent or resolution!"))
    } else {
      message(paste("Stack", stack_name, ": OK (matches reference)"))
    }
  }
}

# ==============================================================================
# Summary
# ==============================================================================

message("\n=== Processing Summary ===")
message("Processed environmental stacks:")
for (stack_file in stacks_to_check) {
  if (file.exists(stack_file)) {
    message(paste("  ✓", basename(stack_file)))
  }
}

message("\nScript 04 complete! Next: Run 05_generate_background.R")
