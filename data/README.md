# Data inventory - Area Overlap package

All paths relative to `github_overlap_package/data/`.
Trimmed to files needed for the Shiny Area Overlap app and the compact overlap script.

## `layers/` (analysis vectors - GeoPackage)

| File | Shiny layer label | Notes |
|------|-------------------|-------|
| `vmes.gpkg` | VMEs | |
| `fishing_spawning.gpkg` | Fishing spawning | |
| `svos_by_group.gpkg` | SVOs by group | |
| `svo_omrader.gpkg` | SVO Omraader | Marginal ice zone removed (see `svo_marginal_ice_zone.gpkg`) |
| `svo_marginal_ice_zone.gpkg` | SVO Marginal ice zone | `version`: `2023-2024` (Meld. St. 21) and `2026` (suggested update) |
| `seabirds_summer.gpkg` | Seabirds summer (SEAPOP) | top 15% area (`sum == 1` only) |
| `seabirds_offseason.gpkg` | Seabirds offseason (SEAPOP) | top 15% area (`sum == 1` only) |
| `chlorophyll_baseline.gpkg` | Chlorophyll (current) | polygonized from mean surface chl-a top 10% mask (2000–2018) |
| `chlorophyll_ssp585.gpkg` | Chlorophyll (SSP585) | polygonized from mean surface chl-a top 10% mask (2020–2100) |
| `carbon_average_top10.gpkg` | Carbon | polygonized from carbon average top 10% mask |
| `current_richness_top10.gpkg` | Future biodiversity | polygonized from current species richness top 10% mask |
| `future_richness_top10.gpkg` | Future biodiversity | polygonized from future richness top 10% mask |
| `alpha_delta_positive_top10.gpkg` | Future biodiversity | polygonized from positive alpha-delta top 10% mask |
| `coastal_habitats.gpkg` | Coastal habitats | HB19 + Stromrike + Wave exposed (unclipped national; Dec 2026) |
| `existing_protection.gpkg` | Existing protection | includes OECM anbefaling 2026 (unclipped) |
| `proposed_protection.gpkg` | Proposed protection | unclipped |
| `liste_a.gpkg` | Liste A | |
| `liste_c_fjords.gpkg` | Liste C | |
| `fjords.gpkg` | Fjords | merged regions |
| `seamounts.gpkg` | Seamounts | |
| `seasonally_ice_covered_areas_15pct.gpkg` | Seasonally ice-covered areas (15 % frequency) | NPolar sea-ice frequency 15%; March max − September min belt |
| `corals.gpkg` | Corals | cold-water coral polygons |
| `territorialgrense.gpkg` | Maritime grenser - territorialgrense | line |
| `grunnlinje.gpkg` | Maritime grenser - grunnlinje | line |

## `Zonation_results/` (CAZ / RBA priority products)

| File | Role |
|------|------|
| `Species_test_20260611_CAZ.rank.compressed.tif` | Full original Zonation CAZ/RBA rank raster (0–1) |
| `RBA_rank_top10.tif` | Top 10% cells (rank >= 0.9); continuous ranks retained |
| `RBA_rank_top30.tif` | Top 30% cells (rank >= 0.7); continuous ranks retained |
| `RBA_rank_top10_polygons.gpkg` | Top 10% outline polygons (4-panel figure C) |
| `RBA_rank_top30_polygons.gpkg` | Top 30% outline polygons (4-panel figure D) |

See `Zonation_results/README.md` for details.

## `reference_for_shiny_app/` (CAZ + study area + MPA masks)

| File | Role |
|------|------|
| `caz_rank.tif` | **CAZ rank raster** (main Zonation surface; same grid as full original above) |
| `mpa_masked.tif` | CAZ masked to study area (Shiny deploy) |
| `mpa_top10.tif` | Top 10% mask (rank >= 0.9) |
| `study_area.gpkg` | Study area polygon |
| `established_mpa_mask.tif` | Established MPA mask |
| `proposed_mpa_mask.tif` | Proposed MPA mask |

## `Bio_Oracle/masks/` (Mean surface chlorophyll only)

Only the two Shiny Chlorophyll layers (mask + display each):

| File | Role |
|------|------|
| `chl_p90__chl_baseline_2000_2018_depthsurf_chl_mean_p90top_mask.tif` | Current surface Mean chl-a top 10% |
| `chl_p90__chl_baseline_2000_2018_depthsurf_chl_mean_p90top_display.tif` | Map display |
| `chl_p90__chl_ssp585_2020_2100_depthsurf_chl_mean_p90top_mask.tif` | Future SSP585 surface Mean chl-a top 10% |
| `chl_p90__chl_ssp585_2020_2100_depthsurf_chl_mean_p90top_display.tif` | Map display |

## `carbon/`

| File | Role |
|------|------|
| `carbon_average_top10.tif` | Carbon average top 10% values |
| `carbon_average_top10_mask.tif` | Presence mask |
| `carbon_average_top10_display.tif` | Map display |

## `current_future_biodiversity/`

| File | Role |
|------|------|
| `current_richness_top10_mask.tif` / `_display.tif` | Current species richness top 10% |
| `future_richness_top10_mask.tif` / `_display.tif` | Future richness top 10% |
| `alpha_delta_positive_top10_mask.tif` / `_display.tif` | Strongest positive change in richness (top 10% of positive deltas) |
| `alpha_delta_negative_bottom10_mask.tif` / `_display.tif` | Strongest negative change in richness (bottom 10% of negative deltas) |

## `OBIS species occurrence records/`

OBIS occurrence points + download/treatment scripts for the Species Occurrence Overlap tab. See that folder’s `README.md`. Large `*.rds` files use Git LFS.

| File | Role |
|------|------|
| `all_obis_species_records.gpkg` | Full OBIS point extract as GeoPackage (core fields; LFS) |
| `records_study_area.rds` | Study-area-clipped points for Shiny |
| `overlap_species_vs_four_columns.csv` | Precomputed species–CAZ/MPA overlap table |
| `scripts/` | Download, clip, label, and QC R scripts |

## Root

| File | Role |
|------|------|
| `overlap_sublayers_vs_four_columns.csv` | Precomputed Area Overlap table used by Shiny |

## Example URLs

```
https://raw.githubusercontent.com/charles-patrick-lavin/md-mpa-area-overlap/main/data/reference_for_shiny_app/caz_rank.tif
https://raw.githubusercontent.com/charles-patrick-lavin/md-mpa-area-overlap/main/data/layers/fjords.gpkg
https://raw.githubusercontent.com/charles-patrick-lavin/md-mpa-area-overlap/main/data/overlap_sublayers_vs_four_columns.csv
```
