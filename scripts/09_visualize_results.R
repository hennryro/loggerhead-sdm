# ==============================================================================
# 09_visualize_results.R
# ==============================================================================
# Purpose: Create publication-quality maps of current and future habitat
#          suitability for loggerhead sea turtles
#
# Inputs:  outputs/pred_*.tif - Prediction rasters
# Outputs: outputs/figures/ - PNG map files
#
# Notes:   Creates global maps and regional insets with coastal masking
#
# Author:  [Your Name]
# Date:    [Date]
# ==============================================================================

# Load required libraries
library(terra)
library(tidyverse)
library(sf)
library(rnaturalearth)
library(patchwork)
library(here)

# Source utility functions
source(here::here("R", "utils.R"))

# Create output directory
create_dir_if_missing("outputs/figures")

# ==============================================================================
# Load Prediction Rasters
# ==============================================================================

message("Loading prediction rasters...")

pred_current <- rast(here("outputs", "pred_current_rf.tif"))
pred_ssp245_2050 <- rast(here("outputs", "pred_ssp245_2050_rf.tif"))
pred_ssp585_2050 <- rast(here("outputs", "pred_ssp585_2050_rf.tif"))

message("Predictions loaded")

# ==============================================================================
# Create Coastal Mask
# ==============================================================================

message("\nCreating coastal mask...")

# Get world coastlines
coastline <- ne_coastline(scale = "medium", returnclass = "sf")

# Buffer coastline by ~50km (0.5 degrees)
coastal_buffer <- st_buffer(coastline, dist = 0.5)

# Convert to terra vector and rasterize
coastal_vect <- vect(coastal_buffer)
coastal_mask <- rasterize(coastal_vect, pred_current, field = 1, background = NA)

# Apply mask to predictions
pred_current_coastal <- pred_current * coastal_mask
pred_ssp245_coastal <- pred_ssp245_2050 * coastal_mask
pred_ssp585_coastal <- pred_ssp585_2050 * coastal_mask

# Save masked predictions
writeRaster(pred_current_coastal, here("outputs", "pred_current_coastal.tif"), overwrite = TRUE)
writeRaster(pred_ssp245_coastal, here("outputs", "pred_ssp245_2050_coastal.tif"), overwrite = TRUE)
writeRaster(pred_ssp585_coastal, here("outputs", "pred_ssp585_2050_coastal.tif"), overwrite = TRUE)

message("Coastal mask applied and saved")

# ==============================================================================
# Calculate Change Maps
# ==============================================================================

message("\nCalculating change maps...")

change_ssp245 <- pred_ssp245_coastal - pred_current_coastal
change_ssp585 <- pred_ssp585_coastal - pred_current_coastal

message("Change maps calculated")

# ==============================================================================
# Get World Boundaries
# ==============================================================================

world <- ne_countries(scale = "medium", returnclass = "sf")

# ==============================================================================
# Convert Rasters to Data Frames
# ==============================================================================

message("\nPreparing data for plotting...")

rast_to_df <- function(r, name = "value", threshold = 0.05) {
  as.data.frame(r, xy = TRUE) |>
    rename(!!name := 3) |>
    filter(!is.na(!!sym(name))) |>
    filter(abs(!!sym(name)) >= threshold)
}

df_current <- rast_to_df(pred_current_coastal, "suitability", threshold = 0.1)
df_ssp245 <- rast_to_df(pred_ssp245_coastal, "suitability", threshold = 0.1)
df_ssp585 <- rast_to_df(pred_ssp585_coastal, "suitability", threshold = 0.1)
df_change_245 <- rast_to_df(change_ssp245, "change", threshold = 0.05)
df_change_585 <- rast_to_df(change_ssp585, "change", threshold = 0.05)

# ==============================================================================
# Define Color Palettes and Themes
# ==============================================================================

suitability_colors <- c("gray95", "khaki", "gold", "orange", "red3")

base_theme <- theme_minimal() +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    plot.subtitle = element_text(size = 12),
    legend.position = "right",
    legend.title = element_text(size = 9),
    legend.text = element_text(size = 8),
    panel.grid = element_line(color = "gray85", linewidth = 0.2),
    panel.background = element_rect(fill = "aliceblue", color = NA)
  )

# ==============================================================================
# Create Global Maps - Suitability
# ==============================================================================

message("\nCreating global suitability maps...")

# Current suitability
p_current <- ggplot() +
  geom_sf(data = world, fill = "gray90", color = "gray60", linewidth = 0.15) +
  geom_tile(data = df_current, aes(x = x, y = y, fill = suitability)) +
  scale_fill_gradientn(
    colors = suitability_colors,
    name = "Nesting Habitat\nSuitability\n(relative probability)",
    limits = c(0, 1),
    breaks = c(0, 0.25, 0.5, 0.75, 1),
    labels = c("Low", "", "Moderate", "", "High")
  ) +
  coord_sf(expand = FALSE) +
  labs(
    title = "Current Nesting Habitat Suitability",
    subtitle = "Loggerhead Sea Turtle (Caretta caretta)",
    x = NULL, y = NULL
  ) +
  base_theme

ggsave(here("outputs/figures", "current_suitability_final.png"), p_current,
       width = 12, height = 6, dpi = 300)
message("  Saved: current_suitability_final.png")

# SSP245 2050
p_ssp245 <- ggplot() +
  geom_sf(data = world, fill = "gray90", color = "gray60", linewidth = 0.15) +
  geom_tile(data = df_ssp245, aes(x = x, y = y, fill = suitability)) +
  scale_fill_gradientn(
    colors = suitability_colors,
    name = "Nesting Habitat\nSuitability\n(relative probability)",
    limits = c(0, 1),
    breaks = c(0, 0.25, 0.5, 0.75, 1),
    labels = c("Low", "", "Moderate", "", "High")
  ) +
  coord_sf(expand = FALSE) +
  labs(
    title = "Projected Nesting Habitat Suitability (2041–2060)",
    subtitle = "SSP2-4.5 (Moderate Emissions Scenario)",
    x = NULL, y = NULL
  ) +
  base_theme

ggsave(here("outputs/figures", "ssp245_2050_final.png"), p_ssp245,
       width = 12, height = 6, dpi = 300)
message("  Saved: ssp245_2050_final.png")

# SSP585 2050
p_ssp585 <- ggplot() +
  geom_sf(data = world, fill = "gray90", color = "gray60", linewidth = 0.15) +
  geom_tile(data = df_ssp585, aes(x = x, y = y, fill = suitability)) +
  scale_fill_gradientn(
    colors = suitability_colors,
    name = "Nesting Habitat\nSuitability\n(relative probability)",
    limits = c(0, 1),
    breaks = c(0, 0.25, 0.5, 0.75, 1),
    labels = c("Low", "", "Moderate", "", "High")
  ) +
  coord_sf(expand = FALSE) +
  labs(
    title = "Projected Nesting Habitat Suitability (2041–2060)",
    subtitle = "SSP5-8.5 (High Emissions Scenario)",
    x = NULL, y = NULL
  ) +
  base_theme

ggsave(here("outputs/figures", "ssp585_2050_final.png"), p_ssp585,
       width = 12, height = 6, dpi = 300)
message("  Saved: ssp585_2050_final.png")

# ==============================================================================
# Create Global Maps - Change
# ==============================================================================

message("\nCreating global change maps...")

# Change SSP245
p_change_245 <- ggplot() +
  geom_sf(data = world, fill = "gray90", color = "gray60", linewidth = 0.15) +
  geom_tile(data = df_change_245, aes(x = x, y = y, fill = change)) +
  scale_fill_gradient2(
    low = "#2166AC", mid = "white", high = "#B2182B",
    midpoint = 0,
    name = "Change in\nSuitability\n\nBlue = Loss\nRed = Gain",
    limits = c(-0.5, 0.5),
    breaks = c(-0.5, -0.25, 0, 0.25, 0.5),
    labels = c("-0.5", "", "0", "", "+0.5")
  ) +
  coord_sf(expand = FALSE) +
  labs(
    title = "Change in Nesting Habitat Suitability",
    subtitle = "SSP2-4.5 (2041–2060) minus Current",
    x = NULL, y = NULL
  ) +
  base_theme

ggsave(here("outputs/figures", "change_ssp245_final.png"), p_change_245,
       width = 12, height = 6, dpi = 300)
message("  Saved: change_ssp245_final.png")

# Change SSP585
p_change_585 <- ggplot() +
  geom_sf(data = world, fill = "gray90", color = "gray60", linewidth = 0.15) +
  geom_tile(data = df_change_585, aes(x = x, y = y, fill = change)) +
  scale_fill_gradient2(
    low = "#2166AC", mid = "white", high = "#B2182B",
    midpoint = 0,
    name = "Change in\nSuitability\n\nBlue = Loss\nRed = Gain",
    limits = c(-0.5, 0.5),
    breaks = c(-0.5, -0.25, 0, 0.25, 0.5),
    labels = c("-0.5", "", "0", "", "+0.5")
  ) +
  coord_sf(expand = FALSE) +
  labs(
    title = "Change in Nesting Habitat Suitability",
    subtitle = "SSP5-8.5 (2041–2060) minus Current",
    x = NULL, y = NULL
  ) +
  base_theme

ggsave(here("outputs/figures", "change_ssp585_final.png"), p_change_585,
       width = 12, height = 6, dpi = 300)
message("  Saved: change_ssp585_final.png")

# ==============================================================================
# Create Regional Inset Maps
# ==============================================================================

message("\nCreating regional inset maps...")

# Base theme for insets (smaller text, no legend)
inset_theme <- theme_minimal() +
  theme(
    plot.title = element_text(size = 10, face = "bold"),
    plot.subtitle = element_text(size = 8),
    legend.position = "none",
    panel.grid = element_line(color = "gray85", linewidth = 0.2),
    panel.background = element_rect(fill = "aliceblue", color = "gray50"),
    axis.text = element_text(size = 6)
  )

# Shared scale for change maps
change_scale <- scale_fill_gradient2(
  low = "#2166AC", mid = "white", high = "#B2182B",
  midpoint = 0,
  limits = c(-0.5, 0.5),
  breaks = c(-0.5, 0, 0.5),
  labels = c("Loss", "0", "Gain"),
  name = "Change in\nSuitability"
)

# Function to create regional plot
make_regional_plot <- function(df, region_name, xlim, ylim, show_legend = FALSE) {
  p <- ggplot() +
    geom_sf(data = world, fill = "gray90", color = "gray60", linewidth = 0.15) +
    geom_tile(data = df, aes(x = x, y = y, fill = change)) +
    change_scale +
    coord_sf(xlim = xlim, ylim = ylim, expand = FALSE) +
    labs(title = region_name) +
    inset_theme

  if (show_legend) {
    p <- p + theme(
      legend.position = "right",
      legend.title = element_text(size = 9),
      legend.text = element_text(size = 8)
    )
  }
  return(p)
}

# SSP245 regional insets
p_med_245 <- make_regional_plot(df_change_245, "Mediterranean", c(-10, 40), c(30, 47))
p_us_245 <- make_regional_plot(df_change_245, "SE United States", c(-100, -70), c(20, 40))
p_japan_245 <- make_regional_plot(df_change_245, "Japan", c(120, 150), c(20, 45))
p_aus_245 <- make_regional_plot(df_change_245, "Australia", c(110, 160), c(-40, -10), show_legend = TRUE)

combined_245 <- (p_med_245 | p_us_245 | p_japan_245 | p_aus_245) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Regional Change in Nesting Habitat Suitability",
    subtitle = "SSP2-4.5 (Moderate Emissions) — 2041–2060 minus Current",
    theme = theme(
      plot.title = element_text(size = 14, face = "bold"),
      plot.subtitle = element_text(size = 11)
    )
  )

ggsave(here("outputs/figures", "regional_change_ssp245.png"), combined_245,
       width = 14, height = 4, dpi = 300)
message("  Saved: regional_change_ssp245.png")

# SSP585 regional insets
p_med_585 <- make_regional_plot(df_change_585, "Mediterranean", c(-10, 40), c(30, 47))
p_us_585 <- make_regional_plot(df_change_585, "SE United States", c(-100, -70), c(20, 40))
p_japan_585 <- make_regional_plot(df_change_585, "Japan", c(120, 150), c(20, 45))
p_aus_585 <- make_regional_plot(df_change_585, "Australia", c(110, 160), c(-40, -10), show_legend = TRUE)

combined_585 <- (p_med_585 | p_us_585 | p_japan_585 | p_aus_585) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Regional Change in Nesting Habitat Suitability",
    subtitle = "SSP5-8.5 (High Emissions) — 2041–2060 minus Current",
    theme = theme(
      plot.title = element_text(size = 14, face = "bold"),
      plot.subtitle = element_text(size = 11)
    )
  )

ggsave(here("outputs/figures", "regional_change_ssp585.png"), combined_585,
       width = 14, height = 4, dpi = 300)
message("  Saved: regional_change_ssp585.png")

# ==============================================================================
# List All Output Figures
# ==============================================================================

message("\n=== All Figures Created ===")
figures <- list.files(here("outputs/figures"), pattern = "\\.png$")
for (f in figures) {
  message(paste(" ", f))
}

message("\nScript 09 complete!")
message("\n=== PROJECT COMPLETE ===")
message("Your SDM analysis for loggerhead sea turtles is finished.")
message("See outputs/figures/ for publication-ready maps.")
message("See outputs/models/ for saved model objects and evaluation results.")
