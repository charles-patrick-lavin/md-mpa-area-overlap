# Zonation_results

Representative Biodiversity Area (RBA) / Core Area Zonation (CAZ) priority-rank products
from MPA Europe (file date stamp 2026-06-11). Rank values are on 0–1; higher = higher priority.

| File | Description |
|------|-------------|
| `Species_test_20260611_CAZ.rank.compressed.tif` | Full original Zonation CAZ/RBA rank raster |
| `RBA_rank_top10.tif` | Cells with rank >= 0.9 (top 10%); continuous ranks retained |
| `RBA_rank_top30.tif` | Cells with rank >= 0.7 (top 30%); continuous ranks retained |
| `RBA_rank_top10_polygons.gpkg` | Top 10% outline polygons (figure panel C; smoothed) |
| `RBA_rank_top30_polygons.gpkg` | Top 30% outline polygons (figure panel D; smoothed) |

Thresholds: top 10% = rank >= 0.9; top 30% = rank >= 0.7.
Polygon layers are the preferred map outlines used in the 4-panel RBA figure
(ksmooth smoothness 1.5), not raw raster-cell boundaries.

