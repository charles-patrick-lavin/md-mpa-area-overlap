# OBIS species occurrence records

Occurrence data and R scripts used for the **Species Occurrence Overlap** tab (MDir MPA Norge 2026).
These data include: Red-listed species, 'rare' species, and incoming species (based on Brattegard 2011).

Source: [OBIS](https://obis.org/data/access/) (Ocean Biodiversity Information System), accessed 26 August 2026.

## Data files

| File | Description |
|------|-------------|
| `all_obis_species_records.gpkg` | Full OBIS point extract (~5.1M points in the download bbox) as GeoPackage. Core occurrence / taxonomy fields only (species names, higher taxonomy, depth, date, dataset, basisOfRecord) — not the full 200+ OBIS attribute dump. ~1.7 GB (Git LFS). |
| `records_study_area.rds` | Slim point table clipped to the study-area polygon (used by Shiny). |
| `meta.rds` | Dataset labels / species counts for the UI. |
| `overlap_species_vs_four_columns.csv` | Precomputed overlap of each species’ points vs established / proposed MPA and CAZ top 10% / 30%. |
| `species_occurrence_records_summary_MPA_Norge.csv` | Per-species summary (source group, Has_SDM, OBIS record counts). |

Species groups include Brattegard (2011), Norwegian Red List (Threatened+), and MPA Europe species without SDMs.

## Scripts (`scripts/`)

| Script | Role |
|--------|------|
| `Brattegard_vs_MPA_Europe.R` | Original comparison / OBIS download scaffold and treatment against MPA Europe lists. |
| `download_obis_with_sdm.R` | Download OBIS for Brattegard / Red List species that **have** an MPA Europe SDM. |
| `download_obis_mismatch_update.R` | Refresh OBIS for name mismatches / Brattegard+Red List updates. |
| `build_species_lookup.R` | Build Dataset labels (Brattegard / Red_List / combinations / MPA_Europe_without_SDM). |
| `prepare_deploy_data.R` | Clip full OBIS GeoPackage to study area, join Dataset labels, write `records_study_area.rds` + overlap CSV. |
| `create_species_summary_csv.R` | Build `species_occurrence_records_summary_MPA_Norge.csv`. |
| `investigate_redlist_gap.R` | QC for Red List species missing from the study-area extract. |

Scripts were written for the local `MD_Anbud_2025` project layout (absolute paths to sibling CSVs / shapefiles). To re-run, point `project_dir` at a checkout that still has:

- `norway_species_list_MPA_Europe.csv`
- `Brattegard_data/Brattegard_appendices_cleaned.csv`
- `rodliste-2021_74_spp.csv`
- `MPA_area_without_Bouvet.shp` (study area)
- `all_obis_species_records.gpkg` (this folder)

## Git LFS

Large `*.rds` / `*.gpkg` under this folder are stored with Git LFS.
