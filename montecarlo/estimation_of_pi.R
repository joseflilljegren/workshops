# nJGL 2022
#
# The Wikipedia page on Monte Carlo methods shows the example of estimating
# pi using the categorisation of random points on a plane:
# https://en.wikipedia.org/wiki/Monte_Carlo_method
#
# This script runs that very same estimations and
library('ggplot2')
library('tidyr')
library('dplyr')

# Conf
#
# Use this many iterations (WARNING: higher numbers give slower computations)
TESTS <- 1000
# Run specific test on using these many random points for each test
N_TEST_POINTS <- c(100, 1000, 10000, 100000) #, 10000, 1000000)
# Iterate these many times on each test:
ITERATIONS_PER_TEST <- 50
#
# Store Monte Carlo results here
test_points <- list()
pi_estimates <- rep(NA, max(TESTS))




# Fucntion to return the Pythagorean distance between {0,0} and {x,y}
pyth_dist <- function(x, y)
{
    sqrt(x^2 + y^2)
}




# A Monte Carlo simulation of random points inside a 1 by 1 plane can be used
# to estimate π by classifying the points as within or outside a perfect
# circle (radius = 1) which touches the plane at {0,1} and {1,0}.
#
# Function to generate data.frame witch [points] number of random points on
# the plane.
get_simulation <- function(n_points=1000)
{
    # Build a dataframe with a random number of points
    points <- data.frame(
        x = runif(n_points),
        y = runif(n_points)
    )
    # Calculate the Pythagorean distance for each set of points to {0,0}
    points$dist <- apply(points, 1, function(x) pyth_dist(x[1], x[2]))
    # Decide which of these points are within the sector segment
    points$within <- factor(points$dist < 1,
                            levels=c(T,F),
                            labels=c("Within", "Outside"))
    
    (points)
}



# Function to visualise the random points on the plane:
plot_points <- function()
{
    # Visualising points is easier if we have coordinates for the circle
    # inside which points would be classified as "within" circle segment.
    #
    # A circle is 1 = x^2 + y^2. To find the line of our circle segment
    # we use that equation to look for y on any known x as:
    # y = sqrt( 1 - x^2 )
    circle <- data.frame(
        x = 0:100/100
    )
    circle$y <- sqrt(1 - circle$x^2)
    # Test the circle
    plot(circle)
    
    ggplot(points, aes(x=x, y=y, color=within)) +
        geom_point(size = .1) +
        geom_line(data=circle, (aes(x=x, y=y, color=NA))) +
        theme_minimal() + theme(legend.position="bottom") + 
        labs(x="", y="", color="")
}




for(n in 1:TESTS){
    # Get a simulation with [n] points
    points <- get_simulation(n)
    
    # The ratio of points within the circle segment to all points is the ratio
    # of the circle-segments area to the area of the plane. Since the circle
    # segment has the radius=1, that ratio is (πr^2) / (2r)^2 or π/4. The ratio
    # is therefore one fourth of π.
    ratio <- sum(points$within == 'Within') / n
    
    # Another way to look at the ratio is that y = (πr^2) / (2r)^2 ≈ .7854 for
    # any [r] since the ratio between the circle segment's aria and the area
    # of the plane always remains the same, and that that ratio (knowing that
    # the area of a circle is πr^2) will contain an algebraically extractable
    # function for π. In this case: π = ratio * 4:
    
    pi_estimates[n] <- ratio * 4
}


# Plot the point estimates of pi on a logarithmic scale. Note that the
# precision increases with a higher number of random points used but that
# many estimates are still far from pi.
ggplot(data.frame(x=1:max(TESTS),
                  pi=pi_estimates),
       aes(x=x, y=pi)) +
    geom_point(size=.25) +
    geom_hline(yintercept=pi, color="red", linetype="dotted") +
    scale_x_log10() +
    scale_y_continuous(limits = c(2,4)) + 
    theme_minimal() +
    labs(y="Estimate", x="Number of random poins on plane (log)")



# Each test looks something like this:
plot_points()
# Fewer points would decrease the resolution, and it would be more likely that 
# the proportions between points inside and outside the circle segment be squed.
points <- get_simulation(10000)
plot_points()




# To see how the precision increases and monte carlo pi estimations converge
# on pi beyond 1000 random points within the circle segments, we should focus
# on specific milestones of random points.
# This iteration focuses on such milestones (10, 100, 1000, etc.) and generates 
# a number of Monte Carlo estimates for each given allotment of random points.
# The distribution of the various estimations should illustrate the increase
# precision of the method as the number of points approaches infinity.
for(n_points in N_TEST_POINTS){
    # This test runs 
    print(paste('Running ',
                ITERATIONS_PER_TEST,
                'test of planes with ',
                n_points,
                'points'))
    
    pi_subtest_estimates <- rep(NA, ITERATIONS_PER_TEST)
    # Run a certain number of estimates using n_points as the number of random
    # points on the plane.
    for(i in 1:ITERATIONS_PER_TEST)
    {
        points <- get_simulation(n_points)
        ratio <- sum(points$within == 'Within') / n_points
        pi_subtest_estimates[i] <- ratio * 4
    }
    
    # Store all estimates into test_points for i number of random points
    # that was used.
    test_points[as.character(n_points)] <- list(pi_subtest_estimates)
}
print('Done.')



# These are the estimates for the various tests using the different numbers of
# points on the plane. With a low number of points, the estimate for π varies
# greatly.
(test_points)


# With an increasing number of random points, the experiment show a 
# convergence towards the true value of pi, and a decreasing standard deviation
# of the estimates produced in the separate tests run at each level
# of number of random points used for the estimates.
(
    data.frame(random_points = names(test_points),
               mean = sapply(test_points, "mean"),
               sd = sapply(test_points, "sd"))
)



# Build and recode a data-frame from the [test_points] to illustrate the
# decreasing spread around the true value for pi as the number of random
# points in the Monte Carlo experiment increases.
#
# The below chart is to be read like this:
# at 100 random points, [ITERATIONS_PER_TEST] tests are done in which 100
# random points are used to estimate pi using the ratio of points assigned
# within the circle-segment. The standard deviation of these estimates is 
# higher than it is for the second box-plot representing the distribution
# of estimates at 1000 points since the random points are more likely to
# land in a ratio within-without the circle segments that mimic the π/4
# ratio that represents the true ratio if infinitely many random points
# were assigned. Approaching infinity, the estimates spread less and less.
# In increasing the number of random points, we increase the precision of
# the pi-estimate.  
ggplot(as.data.frame(test_points) %>%
           gather() %>%
           mutate(key = key %>% as.factor() %>%
                      recode(`X100`="100",
                             `X1000`="1000",
                             `X10000`="10000",
                             `X1e.05`="1000000")
           ),
       aes(x=key, y=value)) +
    geom_boxplot(notch=F) +
    theme_minimal() +
    labs(y=paste('Estimated value of of π at',
                 ITERATIONS_PER_TEST,
                 'tests per group'),
         x="Number of random points on plane during each test")
