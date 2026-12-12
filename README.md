# MDir MPA - Area Overlap analysis (GitHub data package)

Compact Area Overlap data + runner for the MDir MPA Norge work.
Trimmed to inputs needed by the Shiny Area Overlap app and `overlap_analysis.R`.

**Repo:** `charles-patrick-lavin/md-mpa-area-overlap`

## Contents

| Path | Role |
|------|------|
| `overlap_analysis.R` | Compact tidyverse + sf + terra overlap script |
| `data/layers/*.gpkg` | Area Overlap vectors (incl. chlorophyll, carbon, future biodiversity polygons) |
| `data/Zonation_results/` | Full CAZ/RBA rank + top 10%/30% rasters and polygons |
| `data/reference_for_shiny_app/` | **CAZ rank** (`caz_rank.tif`), study area, MPA masks |
| `data/Bio_Oracle/masks/` | Surface Mean chl-a current + SSP585 (mask + display GeoTIFFs) |
| `data/carbon/` | Carbon average top-10% GeoTIFFs (also as `layers/carbon_average_top10.gpkg`) |
| `data/current_future_biodiversity/` | Current / future richness + alpha-delta top-10% GeoTIFFs (also as layers/*.gpkg) |
| `data/overlap_sublayers_vs_four_columns.csv` | Precomputed Area Overlap results for Shiny |
| `data/README.md` | Full data inventory |

## Required R packages

```r
install.packages(c("tidyverse", "sf", "terra"))
```
