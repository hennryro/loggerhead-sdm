# ==============================================================================
# 00_setup.R
# ==============================================================================
# Purpose: Install and load all required packages for the SDM project
#          Set global options for the R session
#
# Inputs:  None (packages are installed/loaded)
# Outputs: None (modifies R environment)
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Clear workspace and set working directory to project root
# Note: This assumes you're running from the project root directory
# If running from RStudio, the .Rproj file will handle this automatically

# List of required packages
required_packages <- c(
  # Spatial data handling
  "terra",      # Modern raster package (replaces raster)
  "sf",         # Simple features for vector data
  
  # Data manipulation and visualization
  "tidyverse",  # Includes dplyr, ggplot2, readr, etc.
  "ggplot2",    # Explicitly load for plotting
  
  # Species occurrence data
  "rgbif",      # GBIF data access
  
  # Data cleaning
  "CoordinateCleaner",  # Clean occurrence records
  
  # Species distribution modeling
  "dismo",      # Distribution modeling tools (includes MaxEnt wrapper)
  "sdm",        # Species distribution modeling framework
  "biomod2",    # Alternative SDM framework
  
  # Mapping
  "tmap",       # Thematic mapping
  
  # Spatial data sources
  "rnaturalearth",  # Natural Earth map data
  "geodata"     # Download climate data (WorldClim, etc.)
)

# Function to check and install packages
install_if_missing <- function(pkg) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    message(paste("Installing", pkg, "..."))
    install.packages(pkg, dependencies = TRUE)
    library(pkg, character.only = TRUE)
  } else {
    message(paste(pkg, "is already installed and loaded."))
  }
}

# Install and load all packages
message("Checking and installing required packages...")
for (pkg in required_packages) {
  install_if_missing(pkg)
}

# Verify all packages are loaded
message("\nVerifying package installation...")
missing <- required_packages[!sapply(required_packages, requireNamespace, quietly = TRUE)]
if (length(missing) > 0) {
  warning(paste("The following packages failed to load:", paste(missing, collapse = ", ")))
} else {
  message("All packages successfully loaded!")
}

# ==============================================================================
# Set Global Options
# ==============================================================================

# Don't treat strings as factors (modern R default, but explicit is good)
options(stringsAsFactors = FALSE)

# Set number of digits to display
options(digits = 4)

# For terra: set temporary directory if needed (uncomment if you have disk space issues)
# terraOptions(tempdir = "data/temp")

# For GBIF: set download timeout (in seconds)
# Increase if you have slow internet
options(timeout = 300)

# Set seed for reproducibility (important for random sampling, model fitting)
set.seed(42)

# Print session info for reproducibility
message("\nSession information:")
print(sessionInfo())

message("\nSetup complete! You can now run the other scripts in sequence.")
