library(janitor)
library(sf)
library(arcgisbinding)
library(mapview)
library(tidyverse)

# August FY25-26 Assessment Roll for Yerba Buena from CED
yb <- read_csv("data/2025_SA96_20250716.csv") %>%
  clean_names() %>%
  mutate(account_number_parcel_number = gsub("-", "", account_number_parcel_number))

# Get active parcels from DataSF
# Cf. https://data.sfgov.org/Geographic-Locations-and-Boundaries/Parcels-Active-and-Retired/acdm-wktn/about_data
parcels <- st_read("https://data.sfgov.org/resource/acdm-wktn.geojson?$limit=9999999&$where=active='true'&$select=blklot,shape")

# blkot = 'Unique Assessor Parcel Number, combination of the Block Number and the Lot Number'
yb_parcels <- parcels %>%
  semi_join(yb, by = c("blklot" = "account_number_parcel_number"))

# Write to shapefile
st_write(yb_parcels, "data/yerba_buena_cbd_parcels_fy25.shp", delete_layer = TRUE)

# Write to ArcGIS to digitize into single polygon
yb_parcels_summarized <- yb_parcels %>%
  st_make_valid() %>%
  summarize(geometry = st_union(geometry)) |>
  add_column(id = 1)

arc.check_product()

arc.write(
  path = fs::path(Sys.getenv("T_DR_ARCGIS_PROJECTS"), "Community_Benfit_Distrcits/Community Benefit Districts.gdb/yerba_buena_fy25"),
  data = yb_parcels_summarized,
  overwrite = TRUE,
  validate = TRUE
)

