# Build species → Dataset lookup with SDM split for Brattegard / Red List.
# Dataset values:
#   Brattegard | Brattegard w/out SDM
#   Red_List   | Red_List w/out SDM
#   Brattegard + Red_List | Brattegard + Red_List w/out SDM
#   MPA_Europe_without_SDM  (MPA Europe has_sdm==FALSE, not in Brattegard/Red List)
#
# "w/out SDM" = not modelled in MPA Europe / definitive current_day set:
#   has_sdm == FALSE, OR species absent from the MPA Europe list.
# Plain "Brattegard" / "Red_List" / "Brattegard + Red_List" = modelled (has_sdm == TRUE).
#
# Ground truth for modelled status is norway_species_list_MPA_Europe.csv has_sdm,
# which should be aligned to Results_September_2026/current_day rasters.

# Seabirds moved from Species Occurrence red-list analysis onto SVO Seabird layers.
# See Results_September_2026/redlist_seabirds_moved_to_svo.csv
load_redlist_seabird_exclusions <- function(project_dir = NULL) {
  candidates <- c(
    if (!is.null(project_dir)) {
      file.path(project_dir, "Results_September_2026/redlist_seabirds_excluded_from_analysis.csv")
    },
    "C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025/Results_September_2026/redlist_seabirds_excluded_from_analysis.csv",
    file.path("Results_September_2026", "redlist_seabirds_excluded_from_analysis.csv")
  )
  path <- candidates[file.exists(candidates)][1]
  if (is.na(path)) return(character())
  excl <- utils::read.csv(path, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  spp_col <- intersect(c("scientific_name", "species"), names(excl))[1]
  if (is.na(spp_col)) return(character())
  unique(as.character(excl[[spp_col]]))
}

build_species_lookup <- function(MPA_spp, brattegard, rodliste_74_spp,
                                 exclude_seabirds_moved_to_svo = TRUE,
                                 project_dir = NULL) {
  mpa_status <- MPA_spp %>%
    transmute(
      species,
      has_sdm = has_sdm %in% c(TRUE, "TRUE", "true", "True", 1, "1")
    ) %>%
    distinct(species, .keep_all = TRUE)

  # If multiple AphiaID rows share a species name, modelled if ANY is TRUE
  mpa_status <- mpa_status %>%
    group_by(species) %>%
    summarise(has_sdm = any(has_sdm), .groups = "drop")

  brattegard_spp <- unique(brattegard$Species)
  rodliste_spp <- unique(rodliste_74_spp$species)
  if (isTRUE(exclude_seabirds_moved_to_svo)) {
    excl <- load_redlist_seabird_exclusions(project_dir)
    if (length(excl)) {
      rodliste_spp <- setdiff(rodliste_spp, excl)
    }
  }

  bg_rl <- full_join(
    tibble(species = brattegard_spp, in_brattegard = TRUE),
    tibble(species = rodliste_spp, in_rodliste = TRUE),
    by = "species"
  ) %>%
    mutate(
      in_brattegard = !is.na(in_brattegard),
      in_rodliste = !is.na(in_rodliste),
      source = case_when(
        in_brattegard & in_rodliste ~ "Brattegard + Red_List",
        in_brattegard ~ "Brattegard",
        in_rodliste ~ "Red_List"
      )
    ) %>%
    left_join(mpa_status, by = "species") %>%
    mutate(
      # Absent from MPA Europe ⇒ not modelled there
      modelled = !is.na(has_sdm) & has_sdm,
      Dataset = if_else(
        modelled,
        source,
        paste0(source, " w/out SDM")
      )
    ) %>%
    dplyr::select(species, Dataset)

  without_SDM_spp <- MPA_spp %>%
    mutate(has_sdm_flag = has_sdm %in% c(FALSE, "FALSE", "false", "False", 0, "0")) %>%
    filter(has_sdm_flag) %>%
    pull(species) %>%
    unique()

  mpa_without_only <- tibble(species = without_SDM_spp) %>%
    filter(!species %in% bg_rl$species) %>%
    mutate(Dataset = "MPA_Europe_without_SDM")

  bind_rows(bg_rl, mpa_without_only) %>%
    distinct(species, .keep_all = TRUE)
}

# Species in Brattegard/Red List that HAVE an SDM (need OBIS download).
brattegard_redlist_with_sdm <- function(MPA_spp, brattegard, rodliste_74_spp) {
  lookup <- build_species_lookup(MPA_spp, brattegard, rodliste_74_spp)
  lookup %>%
    filter(Dataset %in% c(
      "Brattegard",
      "Red_List",
      "Brattegard + Red_List"
    )) %>%
    pull(species) %>%
    unique()
}
