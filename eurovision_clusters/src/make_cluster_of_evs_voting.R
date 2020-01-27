# R

library("igraph")
library("dplyr")

#Prefecences for script during runtime
COMUNITIES <- 11
setwd("~/Repos/_public/workshops/eurovision_clusters/")

# Get relational data
rel <- read.csv2(file="data/mined_esc_voting_scores.csv", sep=";", stringsAsFactors = F)

# Build relational ids based on country-codes
cc <- data.frame(country = sort(unique( c(rel$country_i, rel$country_j) ) ),
                 stringsAsFactors = F)

# Create weights for each country's pressance in different years by counting the
# number of times that countries participated in the finals
weights <- full_join(expand.grid(country_j=unique(cc$country),
                                 year=unique(rel$year),
                                 stringsAsFactors=F),
                     rel %>% group_by(country_j, year) %>%
                       summarise(points = sum(points)) %>%
                       ungroup(),
                     by=c("country_j", "year") )

# Countries with NA-points were not pressent in the final of that year
weights$in_final <- !is.na(weights$points)
weights$points[is.na(weights$points)] <- 0
names(weights)[1] <- "country"

# Country sizes correspond to the total number of votes recieved over the time-
# period of telephone-voting
sizes <- weights %>% group_by(country) %>% summarise(size = sum(points)) %>% ungroup()
sizes <- sizes %>% left_join(cc, by="country")

# Make an edge-id for undirected relations between countries
rel$undir_lid <- sapply(1:nrow(rel), function(x) 
  paste(as.character(min(c(rel$country_i[x],rel$country_j[x]))),
        as.character(max(c(rel$country_i[x],rel$country_j[x]))),
        sep="-")
)

# Make waighted undirected edge-list by summarising votes given and votes recieved on each
# pair of countries
el <- rel %>% group_by(undir_lid) %>% summarise(tot_points = sum(points)) %>% ungroup()
el$country_i <- sapply(el$undir_lid, function(x) strsplit(x, '-')[[1]][1])
el$country_j <- sapply(el$undir_lid, function(x) strsplit(x, '-')[[1]][2])
el <- el[,c("country_i", "country_j", "tot_points", "undir_lid")]

# Build undirected graph and asign weights and labels to igraph-object
g <- graph_from_edgelist(as.matrix(el[,1:2]), directed = F)
# Assign the right size to the right verticy and scale
# sum(V(g)$name != sizes$country) == 0
V(g)$size <- sizes$size
V(g)$size <- ((scale(V(g)$size)+3) * 3) + 2
# Edge-weights are total given and recieved votes between countries
E(g)$votes <- el$tot_points
E(g)$weight <- scale(E(g)$votes) +3

# Dorp edges with weight 0 (no votes between those two countries)
g <- delete.edges(g, which(E(g)$votes==0) )
# Drop countries that never competed
g <- delete.vertices(g, which(V(g)$name %in% c("Monaco", "Andorra")) )

# Test-plot
plot(g, edge.width = E(g)$weight/3,
     curved = .2,
     vertex.label.color="black",
     edge.color = "light gray",
     vertex.label.cex=.5)





# Simple communities:
V(g)$community_membership <- g %>% cluster_walktrap() %>% cut_at(no = COMUNITIES)

# The analysis will apply a hack to, no matter their other community detection,
# which often was in separate one-node communities, force the countries of 
# historical "Serbia and Montenegro" and "montenegro" to belong to whatever
# community "Serbia" has been assigned by the cluster-walktrip:
serbian.community <- V(g)$community_membership[which(V(g)$name == "Serbia")]
V(g)$community_membership[V(g)$name %in% c("Serbia and Montenegro","Montenegro")] <- serbian.community

# Build plottable community-object for clusters:
clusters <- make_clusters(g, V(g)$community_membership, algorithm="cutoff")

# In order to create a layout for the graph that plots members of the same community
# closer to each other, a temporary re-wighting of the plot is performed. This approach
# has been proposed by Antoine Tixiaere (https://github.com/Tixierae/Graphs). The function
# below, pwerofms basically the same task as his weight.community() and resets the weights
# of edges to a high value within communities and a lower value between.
E(g)$within_community <- sapply(ends(g, E(g))[,1], function(x) V(g)[[x]]$community_membership) == sapply(ends(g, E(g))[,2], function(x) V(g)[[x]]$community_membership)

# Create graph with exhagurated weights within communities and calculate a layout
# using the Fruchterman-Reingold algorythm. It takes weight into account, and
# will render strongly weighted nodes near each other.
gg <- g
E(gg)$weight[E(gg)$within_community] <- E(gg)$weight[E(gg)$within_community] * 4
E(gg)$weight[!E(gg)$within_community] <- E(gg)$weight[!E(gg)$within_community] / 4
coords <- layout_with_fr(gg)

# Plot example using community 3
library(RColorBrewer)
colours <- brewer.pal(max(V(gg)$community_membership), "Paired")

# Colour nodes
V(gg)$color <- sapply(V(gg)$community_membership, function(x) colours[x])
# Color edges (between groups in gray and within groups in group color
E(gg)$color <- "gray"
for(i.comm in unique(V(gg)$community_membership) ){
  E(gg)$color[E(gg)$within_community & i.comm == sapply(ends(gg, E(gg))[,1], function(x) V(gg)[[x]]$community_membership)] <- colours[i.comm]
}

# Plot communities with exagurated edge-weights in gg
plot(gg, edge.width = E(gg)$weight/2,
     edge.color = E(gg)$color,
     edge.curved = .3,
     vertex.label.color="black",
     edge.color = "light gray",
     vertex.label.cex=.5,
     layout = coords)

# Plot communities (using the community object clusters), to
# show the community groups
plot(clusters, g, edge.width = (E(g)$weight/5),
     edge.curved = .3,
     vertex.label.color="black",
     edge.color = "light gray",
     vertex.label.cex=.5,
     layout = coords)
