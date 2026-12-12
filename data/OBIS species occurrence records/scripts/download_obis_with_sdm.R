# Download OBIS occurrences for Brattegard / Red List species that HAVE an
# MPA Europe SDM (has_sdm == TRUE). These were not in the original extract.
#
# Run from project folder:
#   setwd("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025")
#   source("species_occurrence_viewer/download_obis_with_sdm.R")
#
# Appends new points into all_obis_species_records.gpkg (after backup).

library(dplyr)
library(tibble)
library(sf)
library(purrr)
library(robis)

project_dir <- "C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025"
app_dir <- file.path(project_dir, "species_occurrence_viewer")
source(file.path(app_dir, "build_species_lookup.R"))

MPA_spp <- read.csv(
  file.path(project_dir, "norway_species_list_MPA_Europe.csv"),
  stringsAsFactors = FALSE
)
brattegard <- read.csv(
  file.path(project_dir, "Brattegard_data/Brattegard_appendices_cleaned.csv"),
  stringsAsFactors = FALSE
)
rodliste_74_spp <- read.csv(
  file.path(project_dir, "rodliste-2021_74_spp.csv"),
  sep = ";",
  stringsAsFactors = FALSE
)

spp_with_sdm <- brattegard_redlist_with_sdm(MPA_spp, brattegard, rodliste_74_spp)
cat("Species to download (Brattegard/Red List with SDM): ", length(spp_with_sdm), "\n")

MPA <- st_read(file.path(project_dir, "MPA_area_without_Bouvet.shp"), quiet = TRUE)
MPA_wgs84 <- st_transform(MPA, 4326) %>% st_make_valid()
bbox_wkt <- st_as_text(st_as_sfc(st_bbox(MPA_wgs84)))

obis_path <- file.path(project_dir, "all_obis_species_records.gpkg")
existing <- st_read(obis_path, quiet = TRUE)
already <- unique(existing$queried_species)
to_get <- setdiff(spp_with_sdm, already)
cat("Already in GeoPackage: ", length(intersect(spp_with_sdm, already)), "\n")
cat("Still to download: ", length(to_get), "\n")

if (!length(to_get)) {
  cat("Nothing new to download.\n")
} else {
  download_obis_species <- function(species_name, geometry_wkt) {
    message("OBIS: ", species_name)
    out <- tryCatch(
      robis::occurrence(scientificname = species_name, geometry = geometry_wkt),
      error = function(e) {
        message("ERROR: ", species_name, " : ", conditionMessage(e))
        NULL
      }
    )
    if (is.null(out) || nrow(out) == 0) return(NULL)
    out %>%
      mutate(queried_species = species_name, source = "OBIS")
  }

  new_records <- map_dfr(to_get, download_obis_species, geometry_wkt = bbox_wkt)

  if (is.null(new_records) || nrow(new_records) == 0) {
    cat("Download finished with 0 records.\n")
  } else {
    new_sf <- new_records %>%
      filter(!is.na(decimalLongitude), !is.na(decimalLatitude)) %>%
      st_as_sf(
        coords = c("decimalLongitude", "decimalLatitude"),
        crs = 4326,
        remove = FALSE
      )

    common_cols <- intersect(names(existing), names(new_sf))
    combined <- bind_rows(
      existing %>% dplyr::select(all_of(common_cols)),
      new_sf %>% dplyr::select(all_of(common_cols))
    )

    backup <- file.path(
      project_dir,
      paste0("all_obis_species_records_backup_", format(Sys.time(), "%Y%m%d_%H%M%S"), ".gpkg")
    )
    file.copy(obis_path, backup)
    if (file.exists(obis_path)) unlink(obis_path)
    st_write(combined, obis_path, layer = "all_obis_species_records", delete_dsn = TRUE, quiet = TRUE)
    cat("Backup: ", backup, "\n")
    cat("Updated GeoPackage rows: ", nrow(existing), " -> ", nrow(combined), "\n")
  }
}

cat("\nNext: source('species_occurrence_viewer/prepare_deploy_data.R')\n")
