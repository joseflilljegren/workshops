# by nJGL - Share and change as you like.
#
# In this script:
# Downlaod and clean the latest COVID-19 data from CSSE
#
# Daily updates on the COVID-19 pandemic is provided by the Center For Systems
# Science and Engineering at the Johns Hopkins university. They regularily update
# csv-files on their public git-hub.

# Use these libraries
library("readr")
library("tidyr")
library("dplyr")

# Work from here:
setwd("~/Repos/_public/workshops/corona")

## The data from CSSE is presented in three separate .csv-files that live
## in a github repository. Their urls consist of this base-url with separate
## files for "Confirmed.csv", "Deaths.csv", and "Revovered.csv" respectively.
BASE_URL <- "https://raw.githubusercontent.com/CSSEGISandData/COVID-19/master/csse_covid_19_data/csse_covid_19_time_series/time_series_19-covid-"


## The three files for confirmed cases, deaths and recovered cases have the same
## structure and could be read and formated with laregely the same code:
load_corona_data <- function(requested_variable="Confirmed"){
  ## Load data from github using `readr`
  url <- paste(BASE_URL, requested_variable, ".csv", sep="")
  df <- read_csv(url)
  # The original data-structure is wide with data from new dates stacking up
  # as columns starting from january 22nd 2020.
  
  ## Rename columns to prepare reshaping of data fram
  first_date <- names(df[5])
  names(df)[1:4] <- c("province","country","lat","long")
  names(df)[5:ncol(df)] <- 1:(ncol(df)-4)
  
  ## Reshape and summarise by country using tidyr and dplyr.
  ## gather() reshapes wide data to long data. Since the columns of days are named
  ##          as numbers, they will be instantely convertable as integers after
  ##          reshaping:
  df_long <- df %>% gather(day, value, 5:ncol(df))
  # Ensure that day is a sortable integer, and sort by country, province and day.
  df_long$day <- as.integer(df_long$day)
  df_long <- df_long[order(df_long$country,
                           df_long$province,
                           df_long$day),]
  # Re-name value-variable
  names(df_long)[which(names(df_long) == "value")] <- tolower(requested_variable)

  ## Restore variable with the actual date corresponding to each day of the pandemic
  df_long$date <- as.Date(first_date, format='%m/%d/%y') - 1 + df_long$day
  
  ## Return data with columns ordered as follows 
  (df_long[,c(2,1,3,4,7,5,6)])
}

## The data returned by the function load_corona_data will hopefully have the
## same structure
csse_data <- list(confirmed = load_corona_data("Confirmed"),
                  deaths = load_corona_data("Deaths"),
                  recovered = load_corona_data("Recovered"))
# Check for structural similarities
sapply(csse_data, nrow)
sapply(csse_data, names)
csse_data$merge_columns <- names(csse_data[[1]])[1:6]

## Merging data into one big data-set using dplyr and inner joins on the
## appropriate columns (that is to say all columns except the value-column)
csse <- csse_data$confirmed %>%
  inner_join(csse_data$deaths, by=csse_data$merge_columns) %>%
  inner_join(csse_data$recovered, by=csse_data$merge_columns)

## To avoid always getting the latest data on github, we save the csse dataset
## to the data-folder for later use.
saveRDS(csse, file = "data/rds/csse.rds")
rm(csse_data)