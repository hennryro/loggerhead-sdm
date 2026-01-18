# ==============================================================================
# 01_download_occurrences.R
# ==============================================================================
# Purpose: Download occurrence records for Caretta caretta from GBIF
#
# Inputs:  None (downloads from GBIF)
# Outputs: data/raw/gbif_occurrences_raw.rds
#
# Notes:   The rgbif package has known issues with occ_download_get().
#          If automatic download fails, this script provides instructions
#          for manual download from the GBIF website.
#
# Author:  Hennry Rodriguez
# Date:    December 17, 2025
# ==============================================================================

# Load required libraries
library(rgbif)
library(tidyverse)
library(here)

# Source utility functions
source(here::here("R", "utils.R"))

# Create output directory if it doesn't exist
create_dir_if_missing("data/raw")

# Scientific name for loggerhead sea turtle
species_name <- "Caretta caretta"

message(paste("Searching GBIF for:", species_name))

# ==============================================================================
# Check Available Records
# ==============================================================================

# First, check how many records are available
occ_count <- occ_count(
  scientificName = species_name,
  hasCoordinate = TRUE,
  hasGeospatialIssue = FALSE,
  year = "2000,2024"
)

message(paste("Found", occ_count, "records with coordinates from 2000 onward"))

# ==============================================================================
# Option 1: Automatic Download (may fail due to rgbif bug)
# ==============================================================================

# Uncomment this section to try automatic download
# If you get an error about "crul_h_pool", use Option 2 instead

# message("Attempting automatic download...")
#
# gbif_download <- occ_download(
#   pred("scientificName", species_name),
#   pred("hasCoordinate", TRUE),
#   pred("hasGeospatialIssue", FALSE),
#   pred_gte("year", 2000),
#   format = "SIMPLE_CSV"
# )
#
# download_ready <- occ_download_wait(gbif_download[1], status_ping = 30)
#
# if (download_ready$status == "SUCCEEDED") {
#   occ_raw <- occ_download_get(download_ready, path = "data/raw", overwrite = TRUE) |>
#     occ_download_import()
#   saveRDS(occ_raw, here("data/raw", "gbif_occurrences_raw.rds"))
#   message("Download complete!")
# }

# ==============================================================================
# Option 2: Manual Download (recommended)
# ==============================================================================

message("\n=== MANUAL DOWNLOAD INSTRUCTIONS ===")
message("The rgbif package has a known bug with occ_download_get().")
message("Please download data manually:\n")
message("1. Go to: https://www.gbif.org/occurrence/search")
message("2. Or use this direct URL with filters pre-applied:")
message("   https://www.gbif.org/occurrence/search?has_coordinate=true&has_geospatial_issue=false&taxon_key=8894817&year=2000,2024")
message("3. Click 'Download' (top right)")
message("4. Choose 'Simple' tab, then click 'Download'")
message("5. Wait for email confirmation, then download the ZIP file")
message("6. Save the ZIP to: data/raw/")
message("7. Run the code below to import the data\n")

# ==============================================================================
# Import Manual Download
# ==============================================================================

# After downloading, find your CSV file
csv_files <- list.files(here("data/raw"), pattern = "\\.csv$", full.names = TRUE)

if (length(csv_files) > 0) {
  message("Found CSV file(s) in data/raw/:")
  print(basename(csv_files))

  # Read the most recent CSV file
  latest_csv <- csv_files[1]
  message(paste("\nImporting:", basename(latest_csv)))

  occ_raw <- read_tsv(latest_csv, show_col_types = FALSE)

  message(paste("Loaded", nrow(occ_raw), "occurrence records"))

  # Save as RDS for faster loading
  saveRDS(occ_raw, here("data/raw", "gbif_occurrences_raw.rds"))
  message("Saved to: data/raw/gbif_occurrences_raw.rds")

} else {
  message("No CSV file found in data/raw/")
  message("Please complete the manual download steps above.")
}

message("\nScript 01 complete! Next: Run 02_clean_occurrences.R")
