# Quick Red List gap check (uses slim app data — fast)
#   setwd("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025")
#   source("species_occurrence_viewer/investigate_redlist_gap.R")

library(dplyr)
library(tibble)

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
rodliste <- read.csv(
  file.path(project_dir, "rodliste-2021_74_spp.csv"),
  sep = ";",
  stringsAsFactors = FALSE
)
records <- readRDS(file.path(app_dir, "data/records.rds"))

rod_unique <- sort(unique(rodliste$species))
dup_names <- sort(unique(rodliste$species[duplicated(rodliste$species)]))

cat("=== Red List file ===\n")
cat("CSV rows: ", nrow(rodliste), "\n", sep = "")
cat("Unique species: ", length(rod_unique), "\n", sep = "")
cat("Names repeated (Norge/Svalbard etc.): ", paste(dup_names, collapse = ", "), "\n", sep = "")

lookup <- build_species_lookup(MPA_spp, brattegard, rodliste)

rl_class <- tibble(species = rod_unique) %>%
  left_join(lookup, by = "species") %>%
  mutate(
    in_MPA_Europe = species %in% unique(MPA_spp$species),
    has_sdm = MPA_spp$has_sdm[match(species, MPA_spp$species)],
    in_Brattegard = species %in% brattegard$Species
  )

cat("\n=== Classification of all unique Red List species ===\n")
print(rl_class %>% count(Dataset, name = "n") %>% arrange(Dataset))

in_app <- records %>%
  filter(grepl("Red_List", Dataset, fixed = TRUE)) %>%
  distinct(species = queried_species, Dataset)

cat("\n=== In Shiny app (OBIS inside study area) ===\n")
print(in_app %>% count(Dataset, name = "n") %>% arrange(Dataset))
cat("Unique Red List spp in app: ", n_distinct(in_app$species), "\n", sep = "")
cat(
  "  (Red_List + Red_List w/out SDM only, excluding 'both': ",
  in_app %>% filter(Dataset %in% c("Red_List", "Red_List w/out SDM")) %>%
    distinct(species) %>% nrow(),
  ")\n",
  sep = ""
)

missing <- rl_class %>%
  filter(!species %in% in_app$species) %>%
  arrange(Dataset, species)

cat("\n=== NOT in app: ", nrow(missing), " species ===\n", sep = "")
print(as.data.frame(missing))

# Optional deeper check: presence in full OBIS RDS (slow ~5–10 min)
do_deep <- FALSE  # set TRUE to also check all_obis_species_records.gpkg
if (do_deep && nrow(missing)) {
  cat("\nDeep check against full OBIS GeoPackage...\n")
  flush.console()
  obis_spp <- unique(
    st_drop_geometry(
      st_read(file.path(project_dir, "all_obis_species_records.gpkg"), quiet = TRUE)
    )$queried_species
  )
  missing <- missing %>%
    mutate(
      in_obis_bbox_extract = species %in% obis_spp,
      likely_reason = if_else(
        in_obis_bbox_extract,
        "In OBIS bbox extract, but 0 points inside study-area polygon",
        "No OBIS records returned for this name in the bbox download"
      )
    )
  print(as.data.frame(missing %>% dplyr::select(species, Dataset, in_obis_bbox_extract, likely_reason)))
}

out <- file.path(app_dir, "redlist_gap_report.csv")
write.csv(missing, out, row.names = FALSE, fileEncoding = "UTF-8")
cat("\nWrote: ", out, "\n", sep = "")
cat(
  "\nTip: set do_deep <- TRUE near the bottom of this script and re-run\n",
  "to separate 'no OBIS download hits' vs 'outside study polygon'.\n",
  sep = ""
)
