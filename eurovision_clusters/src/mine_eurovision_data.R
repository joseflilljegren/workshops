# R
#
# This is a ad-hoc mining-script for data from the eschome dot net. Though this is not the official
# source of the Eurovision Song Contest voting scores, it an easy-enough source to mine, even though
# it presents some peculiar complications including faulty HTML-code and unconvensional site-design
# of eschome.net.
#
# Data is stored to a csv-file
output.file <- "../data/mined_esc_voting_scores.csv"

#http://www.omegahat.org/RCurl/
library("RCurl")
library("XML")

# Data is provided at eschome.net
url <- "https://eschome.net"
uri <- "https://eschome.net/databaseoutput206.php"

# It outputs web-pages with broken html, un-closed tags and generally awfull programming practices.
# Wierdly, each function seem to post form-data to a separate standalone .php-script. The two
# scripts of interest are:
#
# "databaseoutput206.php" : which is able to output points given to a country on a given year, and
# "databaseoutput206.php" : which does the same, but with less detail for years prior to 2016.
#
# The coder names fields in German. Countries are coded with two-letter strings and years with
# a four-character year followed by a capital F, to indicate points given in the Final. We collect
# data for finals only. Fields are called "land", "jahr" (for year).
field_name.country <- 'land'
field_name.year <- 'jahr'


# A manual quicklook at the html of the landing page gives the following years and countries to
# mine for:
countries <- list("AL"="Albania", "AD"="Andorra", "AM"="Armenia", "AU"="Australia", "AT"="Austria", "AZ"="Azerbaijan", "BY"="Belarus", "BE"="Belgium", "BA"="Bosnia & Herzegovina", "BG"="Bulgaria", "HR"="Croatia", "CY"="Cyprus", "CZ"="Czech Republic", "DK"="Denmark", "EE"="Estonia", "FI"="Finland", "FR"="France", "GE"="Georgia", "DE"="Germany", "GR"="Greece", "HU"="Hungary", "IS"="Iceland", "IE"="Ireland", "IL"="Israel", "IT"="Italy", "LV"="Latvia", "LT"="Lithuania", "LU"="Luxembourg", "MT"="Malta", "MA"="Marocco", "MD"="Moldova", "MC"="Monaco", "ME"="Montenegro", "NL"="Netherlands", "MK"="North Macedonia", "NO"="Norway", "PL"="Poland", "PT"="Portugal", "RO"="Romania", "RU"="Russia", "SM"="San Marino", "RS"="Serbia", "CS"="Serbia & Montenegro", "SK"="Slovakia", "SI"="Slovenia", "ES"="Spain", "SE"="Sweden", "CH"="Switzerland", "TR"="Turkey", "UA"="Ukraine", "GB"="United Kingdom", "YU"="Yugoslavia<")
years <- list("2019"="2019F", "2018"="2018F", "2017"="2017F", "2016"="2016F", "2015"="2015F", "2014"="2014F", "2013"="2013F", "2012"="2012F", "2011"="2011F", "2010"="2010F", "2009"="2009F", "2008"="2008F", "2007"="2007F", "2006"="2006F", "2005"="2005F", "2004"="2004F", "2003"="2003", "2002"="2002", "2001"="2001", "2000"="2000", "1999"="1999", "1998"="1998", "1997"="1997", "1996"="1996", "1995"="1995", "1994"="1994", "1993"="1993", "1992"="1992", "1991"="1991", "1990"="1990", "1989"="1989", "1988"="1988", "1987"="1987", "1986"="1986", "1985"="1985", "1984"="1984", "1983"="1983", "1982"="1982", "1981"="1981", "1980"="1980", "1979"="1979", "1978"="1978", "1977"="1977", "1976"="1976", "1975"="1975", "1974"="1974", "1973"="1973", "1972"="1972", "1971"="1971", "1970"="1970", "1969"="1969", "1968"="1968", "1967"="1967", "1966"="1966", "1965"="1965", "1964"="1964", "1963"="1963", "1962"="1962", "1961"="1961", "1960"="1960", "1959"="1959", "1958"="1958", "1957"="1957", "1956"="1956")
years <- list("2019"="2019F", "2018"="2018F", "2017"="2017F", "2016"="2016F", "2015"="2015F", "2014"="2014F", "2013"="2013F", "2012"="2012F", "2011"="2011F", "2010"="2010F", "2009"="2009F", "2008"="2008F", "2007"="2007F", "2006"="2006F", "2005"="2005F", "2004"="2004F", "2003"="2003", "2002"="2002", "2001"="2001", "2000"="2000", "1999"="1999", "1998"="1998")


# Some bad html in the file motivates breaking the html-tree in chunks using regex, and extracting
# data from small chunks of valid html instead.

# Broken img-tags prevent parsing of html by xmlParseString
fix_broken_img_tag <- function(bad_html){ gsub('src=(.*?)\\>', 'src=""/>', bad_html, perl=T) }

# These functions will be used to extract data from requested pages
split_html_into_per_country_observations <- function(res){
  chunks <-  c(t(as.data.frame(str_locate_all(res, "<tr class=\'tr_output_tabelle_[1-9]\'>"))))
  #chunks <- sort(chunks)
  chunks_table_ends <- as.data.frame( str_locate_all(res, "\\</table\\>") )
  chunks <- c(chunks[2:length(chunks)], chunks_table_ends[nrow(chunks_table_ends),'start'] )
  chunks <- as.data.frame(matrix(chunks, ncol=2, byrow=T))
  # Kill chunks from before the second occurance of "</table>"
  closing_table_heads <- as.data.frame( str_locate_all(res,"</thead>") )
  chunks <- chunks[ chunks[,1] > closing_table_heads[nrow(closing_table_heads), 'end'],  ]
  
  (chunks)
}

get_html_subset <- function(x){
  # Grab one subsets of the bad html returned by server
  chunk.start <- x[1] + 1
  chunk.end <- x[2] - 1
  bad_html <- str_trim( substr(result, chunk.start, chunk.end) )
  bad_html <- paste("<tr>", bad_html)
  (bad_html)
}

parse_bad_html <- function(html){
  # Return parsed html-tree from snippet of bad html
  html <- str_replace(html, "&", "and") # Needed to get data from countries like "Bosnia & Herzegovina"
  parsable_html <- str_trim( fix_broken_img_tag( html ) ) # Image-tag is broken
  xmlParseString( parsable_html )
}

get_simple_scoreboard_data <- function(tree){
  # Return data-frame of ONE row of data as harvested from a parsed chunk of ONE data-point
  tds <- getNodeSet(tree, "//td/text()")
  data.frame(year=i.year,
             country_j=countries[[i.country]],
             country_i = xmlValue(tds[[1]]),
             points = xmlValue(tds[[2]]), stringsAsFactors = F)
}



# Prepare to loop for data
dfs <- list()

for (i.year in names(years)){
  cat("Getting points for countries on year ", i.year, fill=T)
  
  for (i.country in names(countries)){
    cat(i.country)
    
    # Fetch data from server by posting data-request to the appropriate online php-script
    result <- postForm(uri=uri,
                       .params=list("land"=i.country,
                                    "jahr"=years[[i.year]]
                       )
    )
    
    # Don't store data-points for countries that were not pressent in that year of competition:
    if( grepl("The country did not participate", result) ){
      cat(" (abs), ")
      next
    }
    
    # Get chunks of bad html
    chunks <- split_html_into_per_country_observations(result)
    
    # Collect list of parsed trees
    chunks_of_html <- apply(chunks, 1, get_html_subset)
    
    # Make list of parsed trees from each chunk of html
    trees <- lapply(chunks_of_html, parse_bad_html)
    
    # Gather scoreboard
    scores <- lapply(trees, function(x) get_simple_scoreboard_data(x))
    scores <- lapply(trees, FUN=get_simple_scoreboard_data)
    scores <- do.call("rbind", scores)
    
    # Clean scores by keeping only competing countries on each year
    scores <- scores[!is.na(scores$country_j),]
    
    # Store scores and move on
    dfs[[length(dfs)+1]] <- scores
    cat(", ")
  }
  
  
  cat("", fill=T)
}


# Consolidate data and write to file
data <- do.call("rbind", dfs)

# Final cleanup
data$points <- as.numeric( str_trim(data$points) )
data$year <- as.numeric( str_trim(data$year) )
data$country_j <- str_trim(data$country_j)
data$country_i[data$country_i == "Bosnia & Herzegovina"] <- "Bosnia and Herzegovina"
data$country_i[data$country_i == "Serbia & Montenegro"] <- "Serbia and Montenegro"

# Write data
write.csv2(data, file=output.file, row.names=F)







