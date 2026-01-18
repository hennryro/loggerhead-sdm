# ==============================================================================
# 02_clean_occurrences.R
# ==============================================================================
# Purpose: Clean occurrence records by removing problematic coordinates
#          and keeping only relevant columns for SDM analysis
#
# Inputs:  data/raw/gbif_occurrences_raw.rds
# Outputs: data/processed/occurrences_cleaned.rds
#          data/processed/occurrences_cleaned.csv
#
# Notes:   Uses CoordinateCleaner package with clean_coordinates() function
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(tidyverse)
library(CoordinateCleaner)
library(sf)
library(here)

# Source utility functions
source(here::here("R", "utils.R"))

# Create output directory if it doesn't exist
create_dir_if_missing("data/processed")

# ==============================================================================
# Load Raw Data
# ==============================================================================

message("Loading raw occurrence data...")

if (!file.exists(here("data/raw", "gbif_occurrences_raw.rds"))) {
  stop("Raw occurrence data not found. Please run 01_download_occurrences.R first.")
}

occ_raw <- readRDS(here("data/raw", "gbif_occurrences_raw.rds"))

message(paste("Loaded", nrow(occ_raw), "raw occurrence records"))

# ==============================================================================
# Basic Coordinate Cleaning
# ==============================================================================

message("\nApplying basic coordinate filters...")

occ_clean <- occ_raw |>
  # Remove missing coordinates
  filter(!is.na(decimalLatitude), !is.na(decimalLongitude)) |>
  # Remove impossible coordinates
  filter(decimalLatitude >= -90, decimalLatitude <= 90) |>
  filter(decimalLongitude >= -180, decimalLongitude <= 180)

message(paste("After basic filtering:", nrow(occ_clean), "records"))

# ==============================================================================
# CoordinateCleaner - Automated Cleaning
# ==============================================================================

message("\nRunning CoordinateCleaner tests...")

# Use clean_coordinates() for automated cleaning
# This flags records with common issues
occ_flagged <- clean_coordinates(
  occ_clean,
  lon = "decimalLongitude",
  lat = "decimalLatitude",
  species = "species",
  countries = "countryCode",
  tests = c(
    "equal",        # Equal lat/lon (likely errors)
    "zeros",        # Zero coordinates
    "centroids",    # Country/province centroids
    "duplicates",   # Duplicate records
    "institutions"  # Records from institutions (zoos, museums)
  )
)

message(paste("After CoordinateCleaner:", nrow(occ_flagged), "records"))

# ==============================================================================
# Select Relevant Columns
# ==============================================================================

message("\nSelecting relevant columns...")

occ_final <- occ_flagged |>
  select(
    species,
    longitude = decimalLongitude,
    latitude = decimalLatitude,
    year,
    country = countryCode,
    basisOfRecord
  )

message(paste("Final cleaned dataset:", nrow(occ_final), "records"))

# ==============================================================================
# Save Cleaned Data
# ==============================================================================

saveRDS(occ_final, here("data/processed", "occurrences_cleaned.rds"))
write_csv(occ_final, here("data/processed", "occurrences_cleaned.csv"))

message("\nCleaned occurrence data saved to:")
message("  - data/processed/occurrences_cleaned.rds")
message("  - data/processed/occurrences_cleaned.csv")

# ==============================================================================
# Summary Statistics
# ==============================================================================

message("\n=== Cleaning Summary ===")
message(paste("Original records:", nrow(occ_raw)))
message(paste("Cleaned records:", nrow(occ_final)))
message(paste("Removed:", nrow(occ_raw) - nrow(occ_final), "records"))
message(paste("Retention rate:", round(100 * nrow(occ_final) / nrow(occ_raw), 1), "%"))
message(paste("Year range:", min(occ_final$year, na.rm = TRUE), "-",
              max(occ_final$year, na.rm = TRUE)))
message(paste("Unique locations:", nrow(unique(occ_final[, c("longitude", "latitude")]))))

message("\nScript 02 complete! Next: Run 03_download_climate.R")
