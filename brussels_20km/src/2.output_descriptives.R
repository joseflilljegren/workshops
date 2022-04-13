# nJGL 2021-08-25
# 20 km BXL

# Get some basic descriptive statistics

hist(bxl$time[bxl$sex=="F"])
hist(bxl$time[bxl$sex=="M"])

decimalhours_to_time <- function(x){
    decimal <- x-floor(x)
    hours <- x - decimal
    secs <- 60 * 60 * decimal
    minutes <- floor(secs/60)
    seconds <- secs - (minutes * 60)
    (paste(hours, minutes, round(seconds), sep=":"))
}

decimalhours_to_time(mean(bxl$time[bxl$sex=="M"], na.rm=T))
decimalhours_to_time(mean(bxl$time[bxl$sex=="F"], na.rm=T))


library(ggplot2)
bxl %>% ggplot(aes(x=time, y=age)) +
    geom_point(size=1)

summary(lm(time ~ age + sex + country + in_team, data=bxl[bxl$time < 3,]))

