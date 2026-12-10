# Build summary CSV of species coverage from the MDir MPA Norge workflow.
#
# Columns:
#   Species, Source, Has_SDM, OBIS_records
#
# Run:
#   setwd("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025")
#   source("species_occurrence_viewer/create_species_summary_csv.R")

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

records_path <- file.path(app_dir, "data/records.rds")
if (!file.exists(records_path)) {
  stop("Missing ", records_path, " — run prepare_deploy_data.R first.")
}
records <- readRDS(records_path)

# Full lookup (includes species with 0 OBIS points in the study area)
lookup <- build_species_lookup(MPA_spp, brattegard, rodliste)

mpa_sdm <- MPA_spp %>%
  transmute(
    species,
    has_sdm_flag = has_sdm %in% c(TRUE, "TRUE")
  ) %>%
  distinct(species, .keep_all = TRUE)

obis_counts <- records %>%
  count(queried_species, name = "OBIS_records") %>%
  rename(Species = queried_species)

summary_df <- lookup %>%
  rename(Species = species) %>%
  left_join(mpa_sdm, by = c("Species" = "species")) %>%
  mutate(
    Source = case_when(
      Dataset %in% c("Brattegard", "Brattegard w/out SDM") ~ "Brattegard",
      Dataset %in% c("Red_List", "Red_List w/out SDM") ~ "Redlist",
      Dataset %in% c(
        "Brattegard + Red_List",
        "Brattegard + Red_List w/out SDM"
      ) ~ "Brattegard_and_Redlist",
      Dataset == "MPA_Europe_without_SDM" ~ "MPA_Europe_without_SDM",
      TRUE ~ NA_character_
    ),
    # Yes only if on MPA Europe list with has_sdm == TRUE
    Has_SDM = if_else(!is.na(has_sdm_flag) & has_sdm_flag, "Yes", "No")
  ) %>%
  left_join(obis_counts, by = "Species") %>%
  mutate(OBIS_records = ifelse(is.na(OBIS_records), 0L, as.integer(OBIS_records))) %>%
  dplyr::select(Species, Source, Has_SDM, OBIS_records) %>%
  arrange(Source, Has_SDM, Species) %>%
  distinct(Species, .keep_all = TRUE)

outfile <- file.path(project_dir, "species_summary_MPA_Norge.csv")
write.csv(summary_df, outfile, row.names = FALSE, fileEncoding = "UTF-8")

cat("Wrote: ", outfile, "\n", sep = "")
cat("Rows: ", nrow(summary_df), "\n\n", sep = "")

cat("By Source:\n")
print(summary_df %>% count(Source, name = "n_species"))

cat("\nBy Source x Has_SDM:\n")
print(summary_df %>% count(Source, Has_SDM, name = "n_species"))

cat("\nSpecies with OBIS_records > 0: ", sum(summary_df$OBIS_records > 0), "\n", sep = "")
cat("Species with OBIS_records == 0: ", sum(summary_df$OBIS_records == 0), "\n", sep = "")

cat("\nRedlist-related (Redlist + Brattegard_and_Redlist):\n")
rl <- summary_df %>% filter(Source %in% c("Redlist", "Brattegard_and_Redlist"))
print(rl %>% count(Source, Has_SDM, name = "n"))
cat("  with OBIS > 0: ", sum(rl$OBIS_records > 0), "\n", sep = "")
cat("  with OBIS == 0: ", sum(rl$OBIS_records == 0), "\n", sep = "")
