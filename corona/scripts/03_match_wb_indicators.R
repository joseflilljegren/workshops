## Combine data with world indicators

# Use these libraries
library("wbstats")
library("ggplot2")


# Load country-data from the World Bank's API
wb_data <- wb(indicator = c("AG.LND.TOTL.K2", # Total land area
                            "EN.POP.DNST",   # Population density
                            "SP.POP.TOTL"),    # Total population
              mrv=1, # Most Recent Value returned instead of specified years
              return_wide=T # Force a wide format of returned data
)
# Structure and rename
wb_data <- wb_data[,4:ncol(wb_data)]
names(wb_data) <- c("wb_country", "area", "popdens", "population")

# Note that all countries in the data from CSSE are not coded in the same way
# as the World bank. This means that we have epedemiological data for
# places that don't match with world bank statics
unique(csse$country)[!unique(csse$country) %in% unique(wb_data$country)]

# This correctional panel should sort out most of them:
wb_correctional_panel <- read_delim(file="data/wb_country_corrections.csv", delim=";")

## Merge with correctional panel, and fill counrty variable with values
## that we assume will merge with the csse-data
wb_data <- wb_data %>% left_join(wb_correctional_panel, by="wb_country")
wb_data$country[is.na(wb_data$country)] <- wb_data$wb_country[is.na(wb_data$country)]
# Now we have fewer problems:
unique(csse$country)[!unique(csse$country) %in% unique(wb_data$country)]
#
#
# The biggest problem is Taiwan. See the world bank: https://datahelpdesk.worldbank.org/knowledgebase/articles/114933-where-are-your-data-on-taiwan
# Guernsey and Jersey are subdivisions of the world-bank country "Channel Islands",
# but implementing it would require merging their cases in the csse-data. As CSSE
# data evolvs, there might be time to re-visit this, for now, these locations will
# go missing.




## Choose two future datasets:
##
## Datasets may be extracted on country or province level.
## For countries, we need to summarise the csse-data by country in order to get
## national statistics of cases.
## For provinces, which offer a higher resolution, additional data is needed
## to calculate, for example, regional populations.

## Merge NATIONAL indicators and CSSE-data by 
df <- csse %>% group_by(country, date, day) %>% summarise(confirmed = sum(confirmed),
                                                          deaths = sum(deaths),
                                                          recovered = sum(recovered)) %>%
  inner_join(wb_data, by="country")
# We should loose some observations, at least for the country "Cruise Ship" which
# obviously does not have world bank indicators.

# Normalise virus data by population
df$confirmed_pc <- (df$confirmed / df$population) * 1000
df$deaths_pc <- (df$deaths / df$population) * 1000
df$recovered_pc <- (df$recovered / df$population) * 1000
# The scale should now be in promille of the national population


## Where is the largest share of the population infected?
df[df$date == max(df$date), c("country","confirmed_pc")] %>% arrange(-confirmed_pc)
# San Marino has long been a leader

## To avoid always getting the latest data on github, we save the csse dataset
## to the data-folder for later use.
saveRDS(df, file = "data/rds/csse_by_country.rds")
