# Download / refresh OBIS for Brattegard + Red List species that have a
# definitive current_day SDM (after has_sdm alignment), and are missing from
# all_obis_species_records.gpkg — plus optionally refresh all mismatched names.
#
# Run:
#   Rscript "C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025/species_occurrence_viewer/download_obis_mismatch_update.R"

library(dplyr)
library(tibble)
library(sf)
library(purrr)
library(robis)
library(readr)

project_dir <- "C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025"
app_dir <- file.path(project_dir, "species_occurrence_viewer")
out <- file.path(project_dir, "Results_September_2026")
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
cat("Brattegard/Red List WITH SDM (current_day-aligned): ", length(spp_with_sdm), "\n")

# Also include scientific names from mismatch report that are newly modelled
mm_path <- file.path(out, "has_sdm_vs_current_day_mismatches.csv")
extra <- character(0)
if (file.exists(mm_path)) {
  mm <- read_csv(mm_path, show_col_types = FALSE)
  extra <- mm %>%
    filter(
      mismatch_type == "in_current_day_absent_from_MPA_Europe_list",
      in_Brattegard %in% TRUE | in_Red_List %in% TRUE,
      !is.na(scientific_name),
      nzchar(scientific_name)
    ) %>%
    pull(scientific_name) %>%
    unique()
  cat("Extra mismatch names (current_day, Brattegard/RL): ", length(extra), "\n")
}

target_spp <- sort(unique(c(spp_with_sdm, extra)))
# Drop placeholder AphiaID_ names
target_spp <- target_spp[!grepl("^AphiaID_", target_spp)]
cat("Total target species for OBIS: ", length(target_spp), "\n")

MPA <- st_read(file.path(project_dir, "MPA_area_without_Bouvet.shp"), quiet = TRUE)
MPA_wgs84 <- st_transform(MPA, 4326) %>% st_make_valid()
bbox_wkt <- st_as_text(st_as_sfc(st_bbox(MPA_wgs84)))

obis_path <- file.path(project_dir, "all_obis_species_records.gpkg")
existing <- st_read(obis_path, quiet = TRUE)
already <- unique(existing$queried_species)
to_get <- setdiff(target_spp, already)
cat("Already in GeoPackage: ", length(intersect(target_spp, already)), "\n")
cat("Still to download: ", length(to_get), "\n")
if (length(to_get)) {
  cat("To download:\n")
  print(to_get)
}

download_obis_species <- function(species_name, geometry_wkt) {
  message("OBIS: ", species_name)
  out <- tryCatch(
    robis::occurrence(scientificname = species_name, geometry = geometry_wkt),
    error = function(e) {
      message("ERROR: ", species_name, " : ", conditionMessage(e))
      NULL
    }
  )
  if (is.null(out) || nrow(out) == 0) {
    message("  → 0 records")
    return(NULL)
  }
  message("  → ", nrow(out), " records")
  out %>%
    mutate(queried_species = species_name, source = "OBIS")
}

if (!length(to_get)) {
  cat("Nothing new to download.\n")
} else {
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
    cat(
      "New queried species added: ",
      length(setdiff(unique(new_sf$queried_species), already)),
      "\n"
    )
  }
}

write_lines(to_get, file.path(out, "obis_downloaded_mismatch_species.txt"))
cat("\nNext: source('species_occurrence_viewer/prepare_deploy_data.R')\n")
