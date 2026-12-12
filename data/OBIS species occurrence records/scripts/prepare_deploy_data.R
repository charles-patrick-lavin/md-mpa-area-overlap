# Prepare slim data for the shinyapps.io Species Occurrence Viewer.
# Run once locally from the MD_Anbud_2025 project folder:
#
#   setwd("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025")
#   source("species_occurrence_viewer/prepare_deploy_data.R")
#
# If a previous run appears "stuck": press Esc, then re-run this file.
# Progress messages are printed at each step (5M+ OBIS rows can take several minutes).

library(dplyr)
library(tibble)
library(sf)

# Spherical s2 predicates can be very slow on large point sets + complex polygons
sf_use_s2(FALSE)

project_dir <- "C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025"
app_dir     <- file.path(project_dir, "species_occurrence_viewer")
data_dir    <- file.path(app_dir, "data")
dir.create(data_dir, showWarnings = FALSE, recursive = TRUE)

source(file.path(app_dir, "build_species_lookup.R"))

msg <- function(...) {
  cat(format(Sys.time(), "%H:%M:%S"), "-", ..., "\n")
  flush.console()
}

# ---- inputs ----
msg("Building species lookup...")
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

species_lookup <- build_species_lookup(MPA_spp, brattegard, rodliste_74_spp)

cat("Species lookup counts (all listed species):\n")
print(species_lookup %>% count(Dataset, name = "n_species") %>% arrange(Dataset))

with_sdm_needed <- brattegard_redlist_with_sdm(MPA_spp, brattegard, rodliste_74_spp)
cat(
  "Brattegard/Red List species WITH MPA Europe SDM: ",
  length(with_sdm_needed), "\n",
  sep = ""
)

# ---- MPA boundary ----
msg("Reading MPA shapefile...")
MPA <- st_read(
  file.path(project_dir, "MPA_area_without_Bouvet.shp"),
  quiet = TRUE
)
MPA_wgs84 <- st_transform(MPA, 4326) %>%
  st_make_valid() %>%
  dplyr::select(geometry)

# ---- OBIS records ----
obis_path <- file.path(project_dir, "all_obis_species_records.gpkg")
if (!file.exists(obis_path)) {
  # legacy fallback
  obis_path <- file.path(project_dir, "all_obis_species_records.rds")
}
msg("Reading OBIS records (large file — may take a few minutes): ", obis_path)
all_records_sf <- if (grepl("\\.gpkg$", obis_path, ignore.case = TRUE)) {
  st_read(obis_path, quiet = TRUE)
} else {
  readRDS(obis_path)
}
msg("Loaded ", nrow(all_records_sf), " rows, ", ncol(all_records_sf), " columns")

keep_cols <- c(
  "queried_species", "scientificName", "eventDate", "depth",
  "Dataset", "datasetName", "decimalLongitude", "decimalLatitude"
)

# Drop Dataset if present, then slim columns ASAP (huge speed/memory win)
if ("Dataset" %in% names(all_records_sf)) {
  all_records_sf <- all_records_sf %>% dplyr::select(-Dataset)
}

slim_cols <- intersect(
  c(
    "queried_species", "scientificName", "eventDate", "depth",
    "datasetName", "decimalLongitude", "decimalLatitude"
  ),
  names(all_records_sf)
)

msg("Slimming columns...")
all_records_sf <- all_records_sf %>% dplyr::select(all_of(slim_cols))

msg("Joining Dataset labels...")
all_records_sf <- all_records_sf %>%
  inner_join(species_lookup, by = c("queried_species" = "species"))
msg("Rows after join (species in lookup only): ", nrow(all_records_sf))

# Coarse bbox filter before expensive polygon test
msg("Coarse bbox filter...")
MPA_wgs84 <- st_transform(MPA_wgs84, 4326) %>% st_make_valid()
bb <- st_bbox(MPA_wgs84)

coords_ok <- !is.na(all_records_sf$decimalLongitude) &
  !is.na(all_records_sf$decimalLatitude)

in_bbox <- coords_ok &
  all_records_sf$decimalLongitude >= bb["xmin"] &
  all_records_sf$decimalLongitude <= bb["xmax"] &
  all_records_sf$decimalLatitude  >= bb["ymin"] &
  all_records_sf$decimalLatitude  <= bb["ymax"]

all_records_sf <- all_records_sf[in_bbox, , drop = FALSE]
msg("Rows inside MPA bbox: ", nrow(all_records_sf))

# Ensure sf with WGS84 points (rebuild from lon/lat — avoids heavy geometries)
msg("Building point geometries...")
if (inherits(all_records_sf, "sf")) {
  all_records_sf <- st_drop_geometry(all_records_sf)
}
all_records_sf <- st_as_sf(
  all_records_sf,
  coords = c("decimalLongitude", "decimalLatitude"),
  crs = 4326,
  remove = FALSE
)

msg("Polygon intersection filter (can take several minutes on large extracts)...")
inside <- st_intersects(all_records_sf, MPA_wgs84, sparse = TRUE)
keep <- lengths(inside) > 0
all_records_sf <- all_records_sf[keep, , drop = FALSE]
msg("Rows inside MPA polygon: ", nrow(all_records_sf))

records <- all_records_sf %>%
  st_drop_geometry() %>%
  dplyr::select(any_of(keep_cols))

dataset_counts <- records %>%
  distinct(Dataset, queried_species) %>%
  count(Dataset, name = "n_species") %>%
  arrange(Dataset)

dataset_choices <- setNames(
  as.list(dataset_counts$Dataset),
  paste0(
    dataset_counts$Dataset,
    " (n = ",
    dataset_counts$n_species,
    ")"
  )
)

msg("Saving deploy RDS files (gzip)...")
saveRDS(records, file.path(data_dir, "records.rds"), compress = "gzip")
saveRDS(MPA_wgs84, file.path(data_dir, "mpa_boundary.rds"), compress = "gzip")
saveRDS(
  list(
    dataset_counts = dataset_counts,
    dataset_choices = dataset_choices
  ),
  file.path(data_dir, "meta.rds"),
  compress = "gzip"
)

# CAZ rank display GeoTIFF for map + violin
caz_src <- file.path(
  project_dir,
  "Results_September_2026",
  "Species_test_20260611_CAZ.rank.compressed.tif"
)
if (!file.exists(caz_src)) {
  stop("Missing CAZ rank raster: ", caz_src)
}
msg("Preparing CAZ rank display raster...")
library(terra)
caz <- terra::rast(caz_src)
# Mask lightly to study-area extent for smaller upload / faster leaflet
caz <- terra::crop(caz, terra::ext(sf::st_bbox(MPA_wgs84)))
if (terra::ncell(caz) > 250000) {
  fact <- ceiling(sqrt(terra::ncell(caz) / 250000))
  caz <- terra::aggregate(caz, fact = fact, fun = "mean")
}
terra::writeRaster(
  caz,
  file.path(data_dir, "caz_rank_display.tif"),
  overwrite = TRUE,
  gdal = c("COMPRESS=LZW")
)
msg("Wrote caz_rank_display.tif")

# Species vs four-column overlap proportions (for sidebar table)
overlap_src <- file.path(
  project_dir,
  "Results_September_2026",
  "overlap_species_vs_four_columns.csv"
)
if (!file.exists(overlap_src)) {
  stop("Missing overlap species table: ", overlap_src)
}
file.copy(
  overlap_src,
  file.path(data_dir, "overlap_species_vs_four_columns.csv"),
  overwrite = TRUE
)
msg("Wrote overlap_species_vs_four_columns.csv")

msg("Done.")
cat("Wrote:\n")
cat(
  " ", file.path(data_dir, "records.rds"),
  " (", round(file.size(file.path(data_dir, "records.rds")) / 1e6, 1), " MB, ",
  nrow(records), " rows)\n",
  sep = ""
)
print(dataset_counts)
