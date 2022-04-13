# nJGL 2021-08-25
# 20 km BXL

setwd('~/Code/sortable/20kmBXL/')

library(dplyr)
library(forcats)

# Load raw data and make it pretty
bxl <- read.csv2('input/scraped_data_raw.csv',
                 sep=",", stringsAsFactors = F)

names(bxl) <- c('url1',
                'pos',
                'nr',
                'name',
                'age',
                'nat',
                'team',
                'km10',
                'km20',
                'avg',
                'rank',
                'team',
                'ramk',
                'sex',
                'city',
                'url2',
                'url3'
                )

bxl <- bxl[,2:(ncol(bxl)-2)]
head(bxl)
tail(bxl)
tail(sort(table(bxl$nr)))

# Kill non-data lines
bxl <- bxl[bxl$nr != '' & bxl$nr != 'Nr',]

# Kill duplocates
bxl <- bxl[!duplicated(bxl$nr),]

# Clean variables
bxl$nr <- sapply(bxl$nr, function(x) substr(x,3,nchar(x))) %>% unname() %>% as.integer()
bxl$tmp <- bxl$pos
bxl$tmp[bxl$tmp == '-'] <- NA
bxl$tmp <- as.integer(bxl$tmp)
bxl$pos <- bxl$tmp
bxl$age <- bxl$age %>% as.integer() # There are non-int ages harvested
bxl$country <- bxl$nat
# Categorise countries
bxl$country[!bxl$country %in% c('BEL','FRA','ITA','DEU','ESP','NLD','GBR','POL')] <- 'XXX'
bxl$country <- bxl$country %>% as.factor() %>%
  fct_recode('Belgium' = 'BEL',
             'France' = 'FRA',
             'Italy' = 'ITA',
             'Germany' = 'DEU',
             'Spain' = 'ESP',
             'Netherlands' = 'NLD',
             'Great Britain' = 'GBR',
             'Poland' = 'POL',
             'Other' = 'XXX')
             
bxl$nat <- as.factor(bxl$nat)
bxl$avg <- as.numeric(bxl$avg)
bxl$rank <- as.integer(bxl$rank)

# The scraped data has this strange format
extract_time_from_strange_format <- function(x){
  hours <- substr(x,1,2)
  minutes <- substr(x,4,5)
  seconds <- substr(x,7,8)
  
  hours[hours=='12'] <- '00'
  (paste(hours,minutes,seconds,sep=":"))
}

bxl$km10 <- extract_time_from_strange_format(bxl$km10)
bxl$km20 <- extract_time_from_strange_format(bxl$km20)

make_decimal_hours <- function(x){
  hours <- substr(x,1,2)
  hours[hours == '0:'] <- '0'
  hours <- as.integer(hours)
  minutes <- as.integer(substr(x,4,5))
  seconds <- as.integer(substr(x,7,8))
  decimals <- ((minutes*60)+seconds) / (60*60)
  
  (hours + decimals)
}

bxl$time <- make_decimal_hours(bxl$km20)
bxl$halftime <- make_decimal_hours(bxl$km10)

bxl$age[bxl$age < 14] <- NA
bxl$age[bxl$age > 92] <- NA
bxl$age[bxl$age %in% c(88)] <- NA
bxl$age[bxl$nr %in% c(88)] <- NA
hist(bxl$age)

bxl$in_team <- bxl$team != ''

head(bxl)
str(bxl)
sum(duplicated(bxl$tmp))


