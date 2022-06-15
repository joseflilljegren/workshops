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



bxl$sex[bxl$sex == 'M'] <- 'Men'
bxl$sex[bxl$sex == 'F'] <- 'Women'

mean(bxl$time[bxl$sex == 'Women'], na.rm=T)
mean(bxl$time[bxl$sex == 'Men'], na.rm=T)

p <- 
ggplot(bxl, aes(x=time, group=sex)) +
    #geom_histogram(data=subset(bxl, sex == 'M'), alpha=.3, fill="red") +
    #geom_histogram(data=subset(bxl, sex == 'F'), alpha=.3, fill="green") +
    #geom_histogram(data=subset(bxl, sex == 'Men'), aes(y = ..density.., fill=sex), color="gray", alpha=.1) +
    #geom_histogram(data=subset(bxl, sex == 'Women'), aes(y = ..density.., fill=sex), color="gray", alpha=.1) +
    geom_density(alpha=0.5, aes(fill=sex)) +
    geom_vline(aes(xintercept=mean(bxl$time[bxl$sex == 'Women'], na.rm=T)),
                   color="turquoise", linetype="dashed", size=1) +
    geom_vline(aes(xintercept=mean(bxl$time[bxl$sex == 'Men'], na.rm=T)),
               color="red", linetype="dashed", size=1) +
    theme_minimal() + theme(legend.position="bottom") +
    labs(fill="Sex", y="Density", x="Hours to complete 20k in Brussels",
         title="Finnishing times of men and women ruding 20k in Brussles 2021",
         subtitle="Density plot by registred sex of participants")
class(bxl$sex)


ggsave(plot=p, filename="~/20k.pdf", with=12, height=6, device="pdf")
p
