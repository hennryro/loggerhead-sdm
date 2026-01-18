# Loggerhead Sea Turtle Habitat Suitability Under Climate Change

## Overview
This project models current and future nesting habitat suitability for loggerhead sea turtles (*Caretta caretta*) using species distribution modeling (SDM) techniques. The analysis projects how climate change may shift suitable nesting habitat under two emissions scenarios (SSP2-4.5 and SSP5-8.5) through 2041–2060.

## Research Question
How will climate change reshape suitable nesting habitat for loggerhead sea turtles, and what does this mean for conservation planning?

## Key Findings
- Current high-suitability nesting habitat is concentrated in the Mediterranean, southeastern United States, Japan, and Australia
- Under both emissions scenarios, suitable habitat is projected to expand poleward
- Some currently important nesting areas (e.g., parts of the Mediterranean) may experience reduced suitability
- Results highlight the need for proactive protection of emerging suitable habitat at higher latitudes

## Methods
- **Occurrence data**: ~193,000 records from GBIF (2000–2024)
- **Environmental variables**: 6 bioclimatic variables from WorldClim v2.1
- **Model**: Random Forest (500 trees)
- **Evaluation**: AUC on held-out test set (70/30 split)
- **Projections**: CMIP6 climate scenarios (MIROC6 model)

## Repository Structure
```
├── scripts/           # R scripts (numbered in order of execution)
├── outputs/figures/   # Publication-ready maps
├── outputs/models/    # Saved model objects
├── R/                 # Helper functions
└── data/              # Data directories (raw data not included due to size)
```

## Selected Figures

### Current Habitat Suitability
![Current suitability](outputs/figures/current_suitability_final.png)

### Projected Change (SSP5-8.5)
![Change SSP585](outputs/figures/change_ssp585_final.png)

### Regional Detail
![Regional change](outputs/figures/regional_change_ssp585.png)

## Data Sources
- **Occurrence records**: [GBIF](https://www.gbif.org/)
- **Current climate**: [WorldClim v2.1](https://www.worldclim.org/)
- **Future climate**: [CMIP6 downscaled](https://www.worldclim.org/data/cmip6/cmip6climate.html)

## How to Run
1. Clone this repository
2. Open `loggerhead-sdm.Rproj` in RStudio
3. Run `scripts/00_setup.R` to install packages
4. Run scripts 01–09 in order (note: raw data must be downloaded separately from GBIF and WorldClim)

## Tools Used
R, tidyverse, terra, sf, randomForest, dismo, ggplot2, rnaturalearth

## Author
Hennry Rodriguez

## License
MIT
```

## Acknowledgments

- GBIF for occurrence data
- WorldClim for climate data
- R package developers for SDM tools

## References

- Elith, J., & Leathwick, J. R. (2009). Species distribution models: ecological explanation and prediction across space and time. Annual Review of Ecology, Evolution, and Systematics, 40, 677-697.
- Fick, S. E., & Hijmans, R. J. (2017). WorldClim 2: new 1km spatial resolution climate surfaces for global land areas. International Journal of Climatology, 37(12), 4302-4315.
