## First analysis and visualisation

# Use these libraries
library("ggplot2")

## Script constants
EXAMPLE_COUNTRY <- "Belgium"

## Load data that we downloaded in the first script:
# source("scripts/01_get_corona_data.R")
csse <- readRDS( "data/rds/csse.rds" )
# Loading the saved data will reduce downloads, but 01_get_corona_data.R should
# be re-run every time you need the new daily data to be downloaded.


## Let's take a moment to think what kind of data structure we have. csse is a 
## long data with three levels and three value-variables like this:
## 
## Level:    Name:  Description
##    1   Country   Country = {region1, region2, region3, etc.}
##    2    Region   Region = {time1, time2, time3, time4, time5 etc.}
##    3      Time   Time = {confirmed, deaths, recovered}
##
## Each country has at least one region, and each country-region has multuple
## times. Each row in the data-frame corresponds in a geographical (country and
## region) observation at a given time (day or date), and each observation 
## has three variiables: confirmed cases, deaths, and recovered patients.
View(csse)
# Note that the geographical variables are tied to the location (region)

## What places has only one region?
countries_and_regions <- csse %>% group_by(country, date) %>% add_tally() %>% ungroup() %>%
  transmute(country, n) %>% group_by(country) %>% summarise(regions=mean(n))
(countries_and_regions[order(-countries_and_regions$regions),])
# It looks like only a handfull of countries have cases sub-devided into regions.
# In a later stage, we will look at treating sub-divisions, but for now, let's explore the
# data on a per-countrry basis.

## Reduce the data to a two-level panel: countries and time by summarising all
## regional values:
df <- csse %>% group_by(country, date, day) %>% summarise(confirmed = sum(confirmed),
                                                    deaths = sum(deaths),
                                                    recovered = sum(recovered))

## The downloaded data can be used to make simple visualisations and 
## analyses straight out of the box.
ggplot(df[df$country == EXAMPLE_COUNTRY,], aes(x=date, y=confirmed)) + 
  geom_line() + labs(title="Corona virus cases:", x="", subtitle=EXAMPLE_COUNTRY)

# Several countries at once show different speed, and starting-points of the outbreak
# and different speeds with which the cases grow perhaps.
ggplot(df[df$country %in% c("Italy","Spain","Germany","Belgium","Sweden","France"),],
       aes(x=date, y=confirmed, color=country) ) +
  geom_line(aes(color=country))

# Two similarly sized countries are Sweden and Balgium.
# Looking at dates after late february makes more sense.
# Looking at cases in a logaritmical scale also make sense.
ggplot(df[df$country %in% c("Belgium","Sweden") & df$date > as.Date("2020-02-20"),],
       aes(x=date, y=confirmed, color=country) ) +
  scale_y_continuous(trans='log10') +
  geom_line()
# Both conutries roughly got ten times as many new cases between march
# 6th and march 16th - a multiplication by 10 in 10 days.


## The original outbeak, of course, started in China. Let's look at China.
ggplot(df[df$country %in% "China",],
       aes(x=date, y=confirmed, color=country) ) +
  geom_line()
# Where the number of new cases has been low and stable since early march.

## In order to compare the deaths and new cases, we should re-structure the
## data to get a long data with confirmed cases, deaths, and recovered cases
## as panels.
df_long <- df %>% gather(status, cases, 4:6)

## Look at China again
ggplot(df_long[df_long$country %in% "China",],
       aes(x=date, y=cases, color=status) ) +
  geom_line()
# Confirmed cases slow down, but recovered patients still keep growing, as do
# deaths. This is because patients need time to eirther recover or die.
# With up to 80000 cases, most seem to be heading for recovery, but there are
# also a considerable number that die.
#
# At this point, it's worth thinking about WHAT kind of data we have, and how
# likely it is to represent the actual situation. Deaths, for example, might be
# a more accurately recorded number, since patiences with milder symptomes may
# never be tested while patients who die in COVID-19-symptoms are more likelt to
# be tested.

## Let's look at deaths in Europe
deaths <- df %>% group_by(country) %>% summarise(deaths=max(deaths))
deaths[order(-deaths$deaths),]

europe <- c("Italy","Spain","France","Germany","United Kingdom","Netherlands","Belgium")
ggplot(df[df$country %in% europe & df$date > as.Date("2020-02-20"),],
       aes(x=date, y=deaths, color=country) ) +
  geom_line(aes(color=country))
# In absolute numbers, the number of deaths is clearly highest in Italy which
# passed 2000 in mid-March.



## Lets turn to looking at some details of the Chinese death-statistics.
chinese_deaths <- df[df$country == "China",c("date","deaths")]
# Create a variable for 
source("scripts/tools/running_mean.R")
chinese_deaths$running_mean <- simple.running.mean(chinese_deaths$deaths,7)
chinese_deaths <- chinese_deaths %>% gather(precission, cases, 2:3)

## Corona virus deaths in china by 
ggplot(chinese_deaths, aes(x=date, y=cases, linetype=precission) ) +
  geom_line()
# By mid february, an infliction point was reached. Still.

x = 1:length(chinese_deaths$running_mean)
y = chinese_deaths$running_mean
sl <- smooth.spline(x,y)
pred <- predict(sl)

plot (x, y, log="xy")
lines(pred, col=2)

ycs.prime <- diff(y)/diff(x)
pred.prime <- predict(sl, deriv=1)

plot(ycs.prime)
lines(pred.prime$y, col=2)

chinese_deaths$deaths
