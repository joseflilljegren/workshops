# nJGL 2022-04-01
#
# The Birthday Paradox - a Monte Carlo verification
#
# The birthday paradox refers to the (often intuitively underestimated) 
# s-shaped relation between group size and the probability that any two persons
# of a group shares the same birthday. As group size increases, the likelihood
# that members share the same birthday increases also. In groups larger than
# only 22 people, it is more likely than not that at least two people share
# the same birthday.
#
# This can be verified using both old-school probabilistic calculations and
# randomized simulations of groups of different sizes. In this script, a 
# Monte Carlo simulation is generated that converges on the probabilistic
# conclusion as the number of Monte Carlo iterations increases.
#
# The reason why the breaking point in the birthday paradox is unexpectedly
# low is based in the increased number of pairwise possibilities of a same
# birthday (which can be any of 365 days of the year) may occur. In any group
# of [n] people, the number of unique birthday tests is expressed by:
# n(n-1) / 2
#
# The conditions of the below examples are simplified so that a year always 
# contains 365 possible birthdays. No kinship, seasonal variations, or other
# biases is assumed to affect the independence of each persons' birthday or
# the equal likelihood of any of the 365 days of a year to be possible birthdays.

# Library requirements
library(ggplot2)
library(dplyr)
library(tidyr)

SAMPLE_RANGE <- 1:70

# The probability of three people NOT having the same birthday is:
# (365/365) * (364/365) * (363/365)
# Note that the first person has no chance of having the same birthday has
# themselves. Mathematically, the formula is better expressed with a factorial
# but R's factorial-function breaks into infinity before factorial(365). This 
# function instead stacks the individual probabilities and multiplies them
# together. As such it is suseptable to minor rounding-errors.
probability <- sapply(SAMPLE_RANGE, function(persons)
    1 - prod(sapply(1:persons, function(days) (365-days+1) / 365))
)

# Function to generate probabilities for each group size using random
# samples. The [sample size] determines the number of random groups that
# are sampled per group-size. sample_size = 100 would test 100 groups of
# people for each group-size.
#
# This uses samlple(replace=T) to allow duplicates among generated days
# within groups of [persons] members. Note that sum() of a vector of logical
# values acts as a count of TRUE values.
#
montecarlo <- function(sample_size){
    sapply(SAMPLE_RANGE, function(persons)
        sum(sapply(1:sample_size, function(x)
            sum(duplicated(sample(1:365, persons, replace=T)))) > 0
        ) / sample_size    
    )    
}
# Compare with:
# - Out of x numbers drawn at random between 1 and x, how likely is it
# that two such numbers are the same?


# Create a data-set that combines the probabalistic calculations
# with various resolutions of montecarlo iterations (that is to say
# the number of random groups of people to test for each group-size)
#
# Note that, without a random seed specified, the simulations will return
# different outputs every time they're executed.
birthday_paradox <- data.frame(
    persons = SAMPLE_RANGE,
    mntc_100 = montecarlo(100),
    mntc_1000 = montecarlo(1000),
    mntc_10000 = montecarlo(10000), # This line might be slow on older computers
    prob = probability
) %>% gather(method, prob, 2:5) %>%
    mutate_if(is.character, as.factor)

# Make these factor levels
levels(birthday_paradox$method) <- 
    c('Montecarlo (100)',
      'Montecarlo (1000)',
      'Montecarlo (10000)',
      'Probabalistic calculation')

# Use ggplot to plot simulations over probabilistic calculations with group
# size on x-axis.
ggplot(birthday_paradox %>%
           filter(method %in% c('Probabalistic calculation','Montecarlo (100)')),
       #                                                                  /\
       #                                                                  |
       # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # /\ # #
       #   OBS: Add zeros here to see how the graph changes with more sampled  #
       #        Monticello iterations when simulating same birthdays among     #
       #        groups in different sizes                                      #
       # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
       aes(x=persons, y=prob, color=method) ) +
    geom_line() +
    theme_minimal() + theme(legend.position = "bottom") +
    labs(title="Probability calculations of the birthday paradox",
         subtitle="Calculated using probabalistics and montecarlo simulations",
         x="Number of persons in a group",
         y="Probability that two people have the same birthday",
         color="Method of calculation:")


 