# load MPA Europe spp. list from Silas
library(dplyr)
library(tibble)
library(sf)
library(robis)
library(purrr)
library(shiny)
library(leaflet)


MPA_spp <- read.csv("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025/norway_species_list_MPA_Europe.csv", sep = ",")

without_SDM <- MPA_spp %>% filter(has_sdm == "FALSE")
with_SDM <- MPA_spp %>% filter(has_sdm == "TRUE")

# load Brattegard appendices species
brattegard <- read.csv("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025/Brattegard_data/Brattegard_appendices_cleaned.csv")

# load Norwegian redlist spp.
rodliste_74_spp <- read.csv("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025/rodliste-2021_74_spp.csv", sep = ";")

# summary
species_summary <- tibble(
  dataset = c("without_SDM", "with_SDM"),
  n_species_in_dataset = c(nrow(without_SDM), nrow(with_SDM)),
  n_brattegard_matches = c(
    sum(brattegard$Species %in% without_SDM$species),
    sum(brattegard$Species %in% with_SDM$species)),
  n_rodliste_match = c(
    sum(rodliste_74_spp$species %in% without_SDM$species),
    sum(rodliste_74_spp$species %in% with_SDM$species))) %>%
  mutate(pct_brattegard_matches = round(100 * n_brattegard_matches / nrow(brattegard), 1)) %>%
  mutate(pct_rodliste_match = round(100 * n_rodliste_match / nrow(rodliste_74_spp), 1))
  


summary <- bind_rows(
  
  tibble(
    species = brattegard$Species[!(brattegard$Species %in% without_SDM$species)],
    dataset = "brattegard",
    SDM = "without_SDM"
  ),
  
  tibble(
    species = brattegard$Species[!(brattegard$Species %in% with_SDM$species)],
    dataset = "brattegard",
    SDM = "with_SDM"
  ),
  
  tibble(
    species = rodliste_74_spp$species[!(rodliste_74_spp$species %in% without_SDM$species)],
    dataset = "rodliste",
    SDM = "without_SDM"
  ),
  
  tibble(
    species = rodliste_74_spp$species[!(rodliste_74_spp$species %in% with_SDM$species)],
    dataset = "rodliste",
    SDM = "with_SDM"
  )
  
) %>%
  distinct() %>%
  arrange(dataset, species, SDM)


# create dataframes of brattegard and rodliste species not contained in Silas' list
mpa_species <- unique(MPA_spp$species)

# Species in Brattegard but not MPA
missing_brattegard <- setdiff(unique(brattegard$Species), mpa_species)

# Species in Red List but not MPA
missing_rodliste <- setdiff(unique(rodliste_74_spp$species), mpa_species)

missing_species <- full_join(
  tibble(species = missing_brattegard, brattegard = TRUE),
  tibble(species = missing_rodliste, rodliste = TRUE),
  by = "species"
) %>%
  mutate(
    dataset = case_when(
      brattegard & rodliste ~ "both",
      brattegard ~ "brattegard",
      rodliste ~ "rodliste"
    )
  ) %>%
  dplyr::select(species, dataset) %>%
  arrange(dataset, species)

missing_species %>%
  count(dataset)



# load study area shapefile for OBIS records extraction
MPA <- st_read("C:/Users/CPL/OneDrive - NIVA/2025/MD_Anbud_2025/MPA_area_without_Bouvet.shp")
plot(MPA$geometry)

MPA_wgs84 <- st_transform(MPA, 4326)
MPA_wgs84 <- st_make_valid(MPA_wgs84)

bbox_wkt <- st_as_text(
  st_as_sfc(
    st_bbox(MPA_wgs84)
  )
)

bbox_wkt
# we need to download records for #1) species without SDM,
# #2) species in Brattegard or Norwegian red list not contained in MPA Europe list (missing_species df)

species_list <- unique(missing_species$species)
length(species_list)

without_SDM_spp <- unique(without_SDM$species)
length(without_SDM_spp)

#download_obis_species <- function(species_name, geometry_wkt) {
#  
#  message("OBIS: ", species_name)
#  
#  out <- tryCatch(
#    robis::occurrence(
#      scientificname = species_name,
#      geometry = geometry_wkt
#    ),
#    error = function(e) {
#      message("ERROR: ", species_name, " : ", conditionMessage(e))
#      NULL
#    }
#  )
#  
#  if (is.null(out) || nrow(out) == 0)
#    return(NULL)
#  
#  out %>%
#    mutate(
#      queried_species = species_name,
#      source = "OBIS"
#    )
#}
#
## extract Brattegard and Red list species
#obis_records_brattegard_redlist <- map_dfr(
#  species_list,
#  download_obis_species,
#  geometry_wkt = bbox_wkt)
#
#
## extract MPA Europe species without SDMs
#obis_records_MPA_Europe_without_SDMs <- map_dfr(
#  without_SDM_spp,
#  download_obis_species,
#  geometry_wkt = bbox_wkt)
#
#
#
#
## Prepare data for leaflet map
#obis_records_brattegard_redlist <- obis_records_brattegard_redlist %>%
#  mutate(group = "Brattegard_Red_List")
#
#obis_records_MPA_Europe_without_SDMs <- obis_records_MPA_Europe_without_SDMs %>%
#  mutate(group = "MPA_Europe_without_SDM")
#
#
## join 
#common_cols <- intersect(
#  names(obis_records_brattegard_redlist),
#  names(obis_records_MPA_Europe_without_SDMs)
#)
#
#all_obis_records <- bind_rows(
#  obis_records_brattegard_redlist %>% select(all_of(common_cols)),
#  obis_records_MPA_Europe_without_SDMs %>% select(all_of(common_cols))
#)
#
#saveRDS(
#  all_obis_records,
#  "OBIS_records_MPA_MDir.rds"
#)
#
#
#all_records_sf <- all_obis_records %>%
#  filter(
#    !is.na(decimalLongitude),
#    !is.na(decimalLatitude)
#  ) %>%
#  st_as_sf(
#    coords = c("decimalLongitude", "decimalLatitude"),
#    crs = 4326,
#    remove = FALSE
#  )
#
## clip records to MPA extent? should be the same for extraction window
#all_records_sf <- st_intersection(
#  all_records_sf,
#  st_make_valid(MPA_wgs84)
#)
#
#
#saveRDS(
#  all_records_sf,
#  "all_obis_species_records.gpkg"
#)



# Leaflet of species records
# load data if saved previously
all_records_sf <- st_read("all_obis_species_records.gpkg", quiet = TRUE)

# Brattegard / Red List split by MPA Europe SDM status:
#   "Brattegard"              = in Brattegard & MPA Europe has_sdm == TRUE
#   "Brattegard w/out SDM"    = in Brattegard & (has_sdm == FALSE OR not in MPA Europe)
#   same pattern for Red_List and Brattegard + Red_List
#   "MPA_Europe_without_SDM"  = MPA Europe has_sdm == FALSE, not in Brattegard/Red List
source("species_occurrence_viewer/build_species_lookup.R")
species_lookup <- build_species_lookup(MPA_spp, brattegard, rodliste_74_spp)

species_lookup %>%
  count(Dataset)

with_sdm_spp <- brattegard_redlist_with_sdm(MPA_spp, brattegard, rodliste_74_spp)
cat(
  "Brattegard/Red List WITH SDM (may need OBIS download): ",
  length(with_sdm_spp), "\n",
  sep = ""
)


# Add dataset source
if ("Dataset" %in% names(all_records_sf)) {
  all_records_sf <- all_records_sf %>%
    select(-Dataset)
}

all_records_sf <- all_records_sf %>%
  left_join(
    species_lookup,
    by = c(
      "queried_species" = "species"
    )
  )



# check join
all_records_sf %>%
  st_drop_geometry() %>%
  count(Dataset)

all_records_sf %>%
  st_drop_geometry() %>%
  filter(is.na(Dataset)) %>%
  distinct(queried_species)


dataset_counts <- all_records_sf %>%
  st_drop_geometry() %>%
  distinct(Dataset, queried_species) %>%
  count(Dataset, name = "n_species")



# Shiny selectInput: names = labels shown; values = what input$group returns.
# Values must match the Dataset column used in filters.
dataset_labels <- setNames(
  dataset_counts$Dataset,
  paste0(
    dataset_counts$Dataset,
    " (n = ",
    dataset_counts$n_species,
    ")"
  )
)





# Filter occurrence points to MPA polygons
# NOTE: OBIS was downloaded with bbox_wkt (rectangular envelope), which is larger
# than the real MPA polygons. Points in the bbox but outside the MPA are dropped
# here — and any species that only had such points disappear from the app counts.
MPA_wgs84 <- st_transform(MPA_wgs84, st_crs(all_records_sf))
MPA_wgs84 <- st_make_valid(MPA_wgs84)

spp_before_mpa <- all_records_sf %>%
  st_drop_geometry() %>%
  distinct(Dataset, queried_species)

n_records_before <- nrow(all_records_sf)

all_records_sf <- st_filter(
  all_records_sf,
  MPA_wgs84,
  .predicate = st_intersects
)

spp_after_mpa <- all_records_sf %>%
  st_drop_geometry() %>%
  distinct(Dataset, queried_species)

lost_to_mpa_filter <- spp_before_mpa %>%
  anti_join(spp_after_mpa, by = c("Dataset", "queried_species"))

cat(
  "MPA filter: records ", n_records_before, " -> ", nrow(all_records_sf), "\n",
  "Species with ≥1 point before filter: ", nrow(spp_before_mpa), "\n",
  "Species with ≥1 point after filter:  ", nrow(spp_after_mpa), "\n",
  "Species lost (points only outside MPA polygons): ", nrow(lost_to_mpa_filter), "\n",
  sep = ""
)
print(lost_to_mpa_filter %>% count(Dataset, name = "n_species_lost"))

# Recalculate species counts AFTER filtering (these feed the Shiny dropdown)
dataset_counts <- all_records_sf %>%
  st_drop_geometry() %>%
  distinct(Dataset, queried_species) %>%
  count(Dataset, name = 'n_species')

# Labels shown in dropdown (names); values returned by input$group (Dataset codes)
dataset_labels <- setNames(
  dataset_counts$Dataset,
  paste0(
    dataset_counts$Dataset,
    ' (n = ',
    dataset_counts$n_species,
    ')'
  )
)

# ---- SHINY APP ----

ui <- fluidPage(
  
  titlePanel('Species Occurrence Viewer'),
  
  sidebarLayout(
    
    sidebarPanel(
      
      selectInput(
        'group',
        'Dataset',
        choices = dataset_labels,
        selected = dataset_counts$Dataset[1]
      ),
      
      uiOutput('species_ui'),
      
      hr(),
      
      textOutput('record_count')
      
    ),
    
    mainPanel(
      leafletOutput('map', height = 800)
    )
  )
)

server <- function(input, output, session) {
  
  output$species_ui <- renderUI({
    
    req(input$group)
    
    spp <- all_records_sf |>
      st_drop_geometry() |>
      filter(Dataset == input$group) |>
      distinct(queried_species) |>
      arrange(queried_species) |>
      pull(queried_species)
    
    selectizeInput(
      'species',
      'Species',
      choices = spp,
      selected = spp[1],
      multiple = FALSE
    )
    
  })
  
  selected_records <- reactive({
    
    if (is.null(input$group) || is.null(input$species)) {
      return(NULL)
    }
    
    all_records_sf %>%
      filter(
        Dataset == input$group,
        queried_species == input$species
      )
    
  })
  
  output$record_count <- renderText({
    
    dat <- selected_records()
    
    if (is.null(dat)) {
      return('Occurrences: 0')
    }
    
    paste('Occurrences:', nrow(dat))
    
  })
  
  output$map <- renderLeaflet({
    
    leaflet() %>%
      addProviderTiles('Esri.OceanBasemap') %>%
      addPolygons(
        data = MPA_wgs84,
        color = 'darkred',
        weight = 1,
        opacity = 0.7,
        fillColor = 'red',
        fillOpacity = 0.05
      )
    
  })
  
  observe({
    
    dat <- selected_records()
    
    if (is.null(dat) || nrow(dat) == 0) {
      return()
    }
    
    bb <- st_bbox(dat)
    
    leafletProxy('map') %>%
      clearMarkers() %>%
      fitBounds(
        lng1 = bb['xmin'],
        lat1 = bb['ymin'],
        lng2 = bb['xmax'],
        lat2 = bb['ymax']
      ) %>%
      addCircleMarkers(
        data = dat,
        lng = ~decimalLongitude,
        lat = ~decimalLatitude,
        radius = 4,
        stroke = FALSE,
        fillOpacity = 0.8,
        popup = ~paste(
          '<b>Queried species:</b>', queried_species,
          '<br><b>OBIS name:</b>', scientificName,
          '<br><b>Date:</b>', eventDate,
          '<br><b>Depth:</b>', depth,
          '<br><b>Category:</b>', Dataset,
          '<br><b>OBIS dataset:</b>', datasetName
        )
      )
    
  })
}

# print() is required when launching via source(); otherwise the app object is not shown
print(shinyApp(ui, server))
