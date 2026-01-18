# ==============================================================================
# 03_download_climate.R
# ==============================================================================
# Purpose: Download current and future bioclimatic variables from WorldClim
#          for SDM analysis
#
# Inputs:  None (downloads from WorldClim/geodata)
# Outputs: data/environmental/ - Climate raster files
#
# Notes:   The geodata package can be unreliable for future climate downloads.
#          This script includes manual download instructions as backup.
#          Resolution: 2.5 arc-minutes (~5km at equator)
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(geodata)
library(terra)
library(here)

# Source utility functions
source(here::here("R", "utils.R"))

# Create output directory if it doesn't exist
create_dir_if_missing("data/environmental")

# ==============================================================================
# Download Current Climate Data
# ==============================================================================

message("=== Downloading Current Climate (1970-2000) ===")
message("This may take a few minutes...\n")

# Try automatic download
tryCatch({
  current_clim <- worldclim_global(
    var = "bio",
    res = 2.5,
    path = here("data/environmental")
  )

  # Save as single stacked file
  writeRaster(
    current_clim,
    filename = here("data/environmental", "worldclim_current.tif"),
    overwrite = TRUE
  )

  message("Current climate data downloaded and saved!")

}, error = function(e) {
  message("Automatic download failed. Checking for existing files...")

  # Check if individual bio files exist (from manual download)
  bio_path <- here("data/environmental/climate/wc2.1_2.5m")
  if (dir.exists(bio_path)) {
    bio_files <- list.files(bio_path, pattern = ".tif$", full.names = TRUE)
    if (length(bio_files) > 0) {
      current_clim <- rast(bio_files)
      writeRaster(current_clim, here("data/environmental", "worldclim_current.tif"), overwrite = TRUE)
      message("Loaded and saved existing climate files!")
    }
  } else {
    message("\nPlease download current climate manually:")
    message("1. Go to: https://www.worldclim.org/data/worldclim21.html")
    message("2. Download 'Bioclimatic variables' at 2.5 minutes resolution")
    message("3. Unzip to: data/environmental/")
    message("4. Re-run this script")
  }
})

# ==============================================================================
# Future Climate - Manual Download Instructions
# ==============================================================================

message("\n=== Future Climate Data ===")
message("The geodata package often fails for future climate downloads.")
message("Please download manually:\n")
message("1. Go to: https://www.worldclim.org/data/cmip6/cmip6climate.html")
message("2. Download these files (2.5 minutes resolution, bioclimatic variables):")
message("   - SSP245, 2041-2060, any GCM model (e.g., MIROC6)")
message("   - SSP585, 2041-2060, any GCM model (e.g., MIROC6)")
message("   - SSP245, 2061-2080 (optional, for 2070 projections)")
message("   - SSP585, 2061-2080 (optional, for 2070 projections)")
message("3. Save the .tif files to: data/environmental/")
message("4. Rename them to:")
message("   - worldclim_ssp245_2050.tif")
message("   - worldclim_ssp585_2050.tif")
message("   - worldclim_ssp245_2070.tif (optional)")
message("   - worldclim_ssp585_2070.tif (optional)")

# ==============================================================================
# Check for Existing Future Climate Files
# ==============================================================================

message("\n=== Checking for existing files ===")

# List of expected files
expected_files <- c(
  "worldclim_current.tif",
  "worldclim_ssp245_2050.tif",
  "worldclim_ssp585_2050.tif"
)

for (f in expected_files) {
  filepath <- here("data/environmental", f)
  if (file.exists(filepath)) {
    r <- rast(filepath)
    message(paste("✓", f, "-", nlyr(r), "layers"))
  } else {
    message(paste("✗", f, "- NOT FOUND"))
  }
}

# ==============================================================================
# Rename Downloaded Files (if needed)
# ==============================================================================

message("\n=== Auto-rename helper ===")
message("If you downloaded files with long names, run this code to rename them:\n")

message('# Example renaming code:')
message('file.rename(')
message('  here("data/environmental", "wc2.1_2.5m_bioc_MIROC6_ssp245_2041-2060.tif"),')
message('  here("data/environmental", "worldclim_ssp245_2050.tif")')
message(')')

# ==============================================================================
# Bioclimatic Variable Reference
# ==============================================================================

message("\n=== Bioclimatic Variables Reference ===")
message("BIO1  = Annual Mean Temperature")
message("BIO2  = Mean Diurnal Range")
message("BIO3  = Isothermality")
message("BIO4  = Temperature Seasonality")
message("BIO5  = Max Temperature of Warmest Month")
message("BIO6  = Min Temperature of Coldest Month")
message("BIO7  = Temperature Annual Range")
message("BIO8  = Mean Temperature of Wettest Quarter")
message("BIO9  = Mean Temperature of Driest Quarter")
message("BIO10 = Mean Temperature of Warmest Quarter")
message("BIO11 = Mean Temperature of Coldest Quarter")
message("BIO12 = Annual Precipitation")
message("BIO13 = Precipitation of Wettest Month")
message("BIO14 = Precipitation of Driest Month")
message("BIO15 = Precipitation Seasonality")
message("BIO16 = Precipitation of Wettest Quarter")
message("BIO17 = Precipitation of Driest Quarter")
message("BIO18 = Precipitation of Warmest Quarter")
message("BIO19 = Precipitation of Coldest Quarter")

message("\nScript 03 complete! Next: Run 04_prepare_environmental.R")
