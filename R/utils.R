# ==============================================================================
# utils.R
# ==============================================================================
# Purpose: Helper functions used across multiple scripts in the SDM project
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# ==============================================================================
# Directory Management
# ==============================================================================

#' Safely create a directory if it doesn't exist
#'
#' @param dir_path Character string. Path to the directory to create
#' @param recursive Logical. Should parent directories be created if needed?
#'                  Default is TRUE.
#' @return Invisibly returns the directory path if successful
#' @examples
#' create_dir_if_missing("outputs/figures")
create_dir_if_missing <- function(dir_path, recursive = TRUE) {
  if (!dir.exists(dir_path)) {
    dir.create(dir_path, recursive = recursive)
    message(paste("Created directory:", dir_path))
  } else {
    message(paste("Directory already exists:", dir_path))
  }
  invisible(dir_path)
}

# ==============================================================================
# Data Validation
# ==============================================================================

#' Check if a data frame has required columns
#'
#' @param df Data frame to check
#' @param required_cols Character vector of required column names
#' @return Logical. TRUE if all columns present, FALSE otherwise
check_required_columns <- function(df, required_cols) {
  missing <- setdiff(required_cols, names(df))
  if (length(missing) > 0) {
    warning(paste("Missing required columns:", paste(missing, collapse = ", ")))
    return(FALSE)
  }
  return(TRUE)
}

# ==============================================================================
# Spatial Utilities
# ==============================================================================

#' Create a study extent from a bounding box
#'
#' @param xmin Minimum longitude
#' @param xmax Maximum longitude
#' @param ymin Minimum latitude
#' @param ymax Maximum latitude
#' @return SpatExtent object from terra package
create_study_extent <- function(xmin, xmax, ymin, ymax) {
  terra::ext(c(xmin, xmax, ymin, ymax))
}

#' Get bounding box from occurrence points
#'
#' @param occ_data Data frame with 'longitude' and 'latitude' columns
#' @param buffer_deg Numeric. Buffer distance in degrees (default 5)
#' @return SpatExtent object
get_occurrence_extent <- function(occ_data, buffer_deg = 5) {
  xmin <- min(occ_data$longitude, na.rm = TRUE) - buffer_deg
  xmax <- max(occ_data$longitude, na.rm = TRUE) + buffer_deg
  ymin <- min(occ_data$latitude, na.rm = TRUE) - buffer_deg
  ymax <- max(occ_data$latitude, na.rm = TRUE) + buffer_deg
  create_study_extent(xmin, xmax, ymin, ymax)
}

# ==============================================================================
# File Path Utilities
# ==============================================================================

#' Construct a file path relative to project root
#'
#' @param ... Character strings. Path components
#' @return Character string. Full path
#' @examples
#' project_path("data", "raw", "occurrences.csv")
project_path <- function(...) {
  file.path(...)
}
