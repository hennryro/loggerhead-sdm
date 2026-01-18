# ==============================================================================
# 05_generate_background.R
# ==============================================================================
# Purpose: Generate background (pseudo-absence) points for SDM model training
#
# Inputs:  data/processed/occurrences_cleaned.rds - Presence points
#          data/processed/env_current.tif - Environmental raster stack
# Outputs: data/processed/background_points.rds - Background point coordinates
#          data/processed/background_points.csv
#
# Notes:   Uses sf::st_sample() for reliable point generation within a
#          buffered convex hull of occurrence points.
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(terra)
library(sf)
library(tidyverse)
library(here)

# Source utility functions
source(here::here("R", "utils.R"))

# Set seed for reproducibility
set.seed(42)

# Create output directory
create_dir_if_missing("data/processed")

# ==============================================================================
# Load Data
# ==============================================================================

message("Loading occurrence data...")

if (!file.exists(here("data/processed", "occurrences_cleaned.rds"))) {
  stop("Cleaned occurrence data not found. Please run 02_clean_occurrences.R first.")
}

occ_data <- readRDS(here("data/processed", "occurrences_cleaned.rds"))

message(paste("Loaded", nrow(occ_data), "presence points"))

# Load environmental raster to define sampling extent
if (!file.exists(here("data/processed", "env_current.tif"))) {
  stop("Environmental raster not found. Please run 04_prepare_environmental.R first.")
}

env_stack <- rast(here("data/processed", "env_current.tif"))

message("Loaded environmental raster stack")

# ==============================================================================
# Convert Occurrences to Spatial Points
# ==============================================================================

occ_points <- occ_data |>
  st_as_sf(coords = c("longitude", "latitude"), crs = "EPSG:4326")

message(paste("Created", nrow(occ_points), "spatial presence points"))

# ==============================================================================
# Define Background Sampling Area
# ==============================================================================

# Create buffered convex hull around occurrence points
# Buffer in degrees (1 degree ≈ 111 km at equator)
buffer_distance <- 5  # degrees (~550 km)

message(paste("\nCreating buffered convex hull with", buffer_distance, "degree buffer..."))

# Create convex hull and add buffer
occ_hull <- occ_points |>
  st_union() |>
  st_convex_hull()

sampling_area <- st_buffer(occ_hull, dist = buffer_distance)

message("Background sampling area created")

# ==============================================================================
# Generate Background Points
# ==============================================================================

# Number of background points (10x presence points is common practice)
n_presence <- nrow(occ_points)
n_background <- n_presence * 10

message(paste("\nGenerating", n_background, "background points..."))
message(paste("Ratio: 1 presence :", n_background / n_presence, "background"))

# Use st_sample for reliable point generation (avoids rasterize issues)
# Sample extra points to account for any that fall outside valid areas
background_sf <- st_sample(sampling_area, size = n_background * 2, type = "random")

# Convert to data frame with coordinates
background_coords <- data.frame(
  longitude = st_coordinates(background_sf)[, 1],
  latitude = st_coordinates(background_sf)[, 2],
  type = "background"
)

# Take exactly n_background points
if (nrow(background_coords) > n_background) {
  background_coords <- background_coords |>
    slice_sample(n = n_background)
}

message(paste("Generated", nrow(background_coords), "background points"))

# ==============================================================================
# Remove Duplicates and Check Overlap
# ==============================================================================

message("\nVerifying background points...")

# Remove duplicates
n_before <- nrow(background_coords)
background_coords <- background_coords |>
  distinct(longitude, latitude, .keep_all = TRUE)

if (nrow(background_coords) < n_before) {
  message(paste("Removed", n_before - nrow(background_coords), "duplicate points"))
}

# Check for overlap with presence points (round to 4 decimal places)
presence_rounded <- occ_data |>
  mutate(
    lon_round = round(longitude, 4),
    lat_round = round(latitude, 4)
  )

background_rounded <- background_coords |>
  mutate(
    lon_round = round(longitude, 4),
    lat_round = round(latitude, 4)
  )

overlap <- inner_join(
  background_rounded,
  presence_rounded,
  by = c("lon_round", "lat_round")
)

if (nrow(overlap) > 0) {
  message(paste("Removing", nrow(overlap), "background points overlapping with presence"))
  background_coords <- background_coords |>
    mutate(lon_round = round(longitude, 4), lat_round = round(latitude, 4)) |>
    anti_join(presence_rounded, by = c("lon_round", "lat_round")) |>
    select(longitude, latitude, type)
}

message(paste("Final background points:", nrow(background_coords)))

# ==============================================================================
# Save Background Points
# ==============================================================================

saveRDS(background_coords, here("data/processed", "background_points.rds"))
write_csv(background_coords, here("data/processed", "background_points.csv"))

message("\nBackground points saved to:")
message("  - data/processed/background_points.rds")
message("  - data/processed/background_points.csv")

# ==============================================================================
# Summary
# ==============================================================================

message("\n=== Background Generation Summary ===")
message(paste("Presence points:", n_presence))
message(paste("Background points:", nrow(background_coords)))
message(paste("Ratio:", round(nrow(background_coords) / n_presence, 1), ": 1"))
message(paste("Sampling area: Buffered convex hull (", buffer_distance, "deg buffer)"))

message("\nScript 05 complete! Next: Run 06_fit_models.R")
