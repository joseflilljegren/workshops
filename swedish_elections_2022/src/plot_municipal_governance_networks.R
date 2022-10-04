# nJGL 2022-09-11
# Use data from Swedish Regions and Municipalities to plot relations between
# Swedish political parties and their coalitions on municipal level during 
# the mandates of 2018-2022.

# Use these libraries
library(dplyr)
library(ggplot2)
library(igraph)

# Store plots here
p <- list()

# Load this data
## Party abriviations
parties <- c('m', 'c', 'l',
             'kd', 's', 'v',
             'mp', 'sd', 'local')

## Plotting colours for parties
party_colours <- c('#92d0fc','#0c6310','#3165de',
                   '#9931de','#d1180f','#82010c',
                   '#97c98d','#8a6424','#ababab')

## Party names (Swedish)
party_names <- c('Moderaterna','Centerpartiet','Liberalerna',
                 'Kristdemokraterna','Socialdemokraterna','Vänsterpartiet',
                 'Miljöpartiet','Sverigedemokraterna','Local parties')

## Municipal voting results for 2018 from:
## https://historik.val.se/val/val2018/slutresultat/K/rike/index.html
res2018 <- c(.2006, .0967, .0681,
             .0520, .2758, .0769,
             .0462, .1274, .0095 + .0468)

## Municipal coalitions provided by SKR (Swedish Regions and Municipalities)
mun <- read.csv2('data/municipal_covernance.csv',
                 stringsAsFactors = F)

names(mun) <- c(
    'municipality',
    'code',
    parties,
    'local_name',
    'XXX',
    'cat',
    'style',
    'chairman',
    'XXX'
)
mun <- mun[!is.na(mun$code),names(mun)[names(mun) != 'XXX']]


# Recode
## Party participation in governing alliance should be coded as 1 or 0:
mun[3:11] <- lapply(mun[3:11], function(x) as.numeric(x != ''))

## Factors should be in English
mun$style <- mun$style %>%
    as.factor() %>%
    recode_factor(Minoritet = 'Minority', Majoritet = 'Majority')

mun$cat <- mun$cat %>%
    as.factor() %>%
    recode_factor(B = 'Right-wing', BL = 'Mixed', V = 'Left-wing', Ö = 'Other')


# Generate adjacency matrix (wieghted by coalition size or not).
get_adjm <- function(df, rel=F){
    df <- df[1, parties]
    participating_parties <- sum(df[1,])
    r <- matrix(rep(unlist(df[1,]), ncol(df)), nrow=ncol(df), byrow=T)
    r[ which(r[1,] != 1), ] <- c(rep(0,ncol(r)))
    colnames(r) <- rownames(r) <- names(mun[3:11])
    if(rel == T){r <- r / participating_parties}
    
    # Output: An adjacency matrix of ruling party relations. Parties are
    #         connected in the network if they rule together
    (r)
}

# Two aggregate adjacency matrecies, one absolute and one weighted by coalition
# size:
# In a coalition between only two parties, each party would have more influence
# than if the coalition consisted of six parties. In the weighted adjacency
# matrix, each unit of weight represents something like the power to govern
# one municipality as if being in two coalitions of two parties in two 
# municipalities reflects the same party influence as governing alone in one
# municipality.
am_abs <- Reduce("+", lapply(1:nrow(mun), function(x) get_adjm(mun[x,])))
am <- Reduce("+", lapply(1:nrow(mun), function(x) get_adjm(mun[x,], rel=T)))

# In how many municipalities do each party
rule <- data.frame(party = parties,
                   muns = sapply(1:ncol(am_abs), function(x) am[x,x]),
                   muns_abs = sapply(1:ncol(am), function(x) am_abs[x,x]),
                   colour = party_colours
)
#rule <- rule[order(-rule$muns),]
rule$votes <- sapply(rule$party, function(x) res2018[which(parties == x)])
rule$contrafactual <- rule$votes * sum(rule$muns)
rule$diff <- rule$contrafactual - rule$muns

# Check the number of municipalities in which the parties are part of the ruling
# coalition before ploting this data:
(rule[,c('party', 'muns_abs')])

# In how many municipalities do the parties take part in municipal governance?
(
    p$governance <-
        ggplot(rule, aes(x=reorder(party, -muns_abs), y=muns_abs)) +
        geom_bar(stat="identity", fill=rule$colour) +
        theme_minimal() +
        labs(title="Number of municipalities where parties form ruling coalition",
             subtitle="Note that a party is counted as part of a ruling coalition regardless of their number of mandates",
             x="Party", y="Municipalities")
)

# What would the relative difference be if parties formed coalitions that 
# landed them parts in ruling coalitions according to their electoral support
# in stead of their negotiated partisan alliances?
(
    p$contrafactual <-
        ggplot(rule, aes(x=reorder(party, muns), y=diff)) +
        geom_bar(position="dodge", stat="identity", fill=rule$colour) +
        coord_flip() +
        theme_minimal() +
        labs(title="Difference of contrafactual municipal governance based on aggregate electoral support 2018-2022",
             subtitle="Aggregate electoral support is compared to actual influence in municipalites as bartered by governing coalitions.",
             x="Party", y="Equivilant of ruling majority in 1 municipality")
)








# Build network from adjacency matrix
g <- simplify(graph_from_adjacency_matrix(am,
                                          mode="undirected",
                                          weighted=T))

# Establish vertex and edge attributes
V(g)$label <- party_names
V(g)$size <- sapply(V(g)$name, function(x) rule$muns[rule$party == x] / 2)
V(g)$color <- sapply(V(g)$name, function(x) rule$colour[rule$party == x])
E(g)$size <- E(g)$weight / 2

# Plot network (igraphs don't store nicely like ggplot does)
layout <- layout.circle(g)
plot(g,
     edge.curved = .3,
     vertex.label.color="black",
     edge.color =  rgb(.7,.7,.7,.7),
     edge.width=E(g)$size,
     layout = layout)

