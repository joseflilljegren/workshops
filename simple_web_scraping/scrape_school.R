# Web scraping with SamHack 25/4 2018.
# nJGL 2018 - This code is free for all to use and modyfy for any purpose.






### STEP 1 ###
# We will scrape the catalogue of employees at the department for geography
# and economic history at Ume?? University - Sweden.

# This data is here:
# 1:1
victim_url <- 'http://www.geoekhist.umu.se/om-institutionen/personal'

### STEP 2 (R only) ###
# Scraping uses these libraries in R requires the XML-package. If it is not 
# available, install it:
if (!require("XML")) install.packages("XML")
require(XML)







### STEP 3 ###
# 3:1
# Use the html-parser to create a DOM-tree on which we can throw xpath expressions
tree <- htmlParse(victim_url, encoding="utf-8")

# 3:2
# Look at what kind of data object we created
class(tree)
# 3:4
# Printing the object outputs raw html. Let's look at that:
tree







### STEP 4 ###
# Look at the victim url.
# (html from one entry is in 'oattern_umu_roll_clean.xml')
#
# Does it seem to be a web page that loads all the data from the initial
# http-request, or is there any ajax involved. If you can see all the data
# you would want in the source-code, this is generally a good sign.
#
# Identify the xml-structure which would lead you to the data-points that you
# are interested in. This example contains no nested loops. For each scrapable
# unit, there are only single data-points like name, email, picture and so on.

# The xpath we're using have this following syntax:
# // (start at the begining of the tree)
# span (match a span-tag)
# [@class] (match span tags with the attribute class)
# ="personName" (match span-tags with class set to "personName")

# 1) We want the name of the employee.
# The name is stored in a <span>-tag with the attribute class set to
# "personName" inside a <div>-tag with class set to "personInfo".
# 4:1
names <- getNodeSet(tree, '//span[@class="personName"]')

# 4:2
# getNodeSet() returns a NodeSet for each matching tag.
class(names)

# 4:3
# Access the text between the tag's start- and end-tag using .text
# look at a name
a_name <- names[[1]]
xmlValue(a_name)

# 4:4
# Look att all the names:
unlist(lapply(names, xmlValue))

# 4:5
# Note that in R, we could have supplied the function xmlValue already to getNodeSet
# to get the same result
unlist(getNodeSet(tree, '//span[@class="personName"]', fun="xmlValue"))


# 2) We want the email address
# The raw email adress is inside a span-tag without any attributes. It is,
# however, nested inside an <a>-tag with the class set to both "mail" and
# "linkableItem"
# 4:6
emails <- getNodeSet(tree, '//a[@class="mail linkableItem"]/span')

# This match is identical:
emails <- getNodeSet(tree, '//a[starts-with(@class,"mail")]/span')

# 4:7
# Look at all the emails
unlist(lapply(emails, xmlValue))

# 4:8
# But at this point, there is an error in our scraping!
length(emails) == length(names)

# Some people have no email adresses. The number of finds are uneven.
# It is essential to treat missing data as a part of the scraping process.
# We will solve this by collecting each person on a per-person basis in a loop
# to make sure to get missing data too.







### STEP 5 ###
# Prepare to store the data that we want to fetch. In R we use a regular dataframe.
# Unfortunately we need to pre-define the number of columns. In this case it's five.

# 5:2
# The final output will be stored in
df = as.data.frame(matrix(ncol=5, nrow=0))


### STEP 6 ###
# To collect data on a per-individual basis. We'll find structures for
# each individual, loop through them, and collect available info on a per-
# individual basis.

# 6:1
# How many employees are there?
employee_ids <-  getNodeSet(tree, '//div[@class="personContainer"]/@id')
length(employee_ids)

# 6:3
# We'll have to look deep into the list-structure to get all id:s as a vector
employee_ids
employee_ids <- unlist(lapply(employee_ids, function(x) x[[1]]))
employee_ids

# NOTA BENE
# The xpath-request was for the id-attribute of each personContainer-tag.
# Since the id-attribute seems to contain the CAS-login-name, we can hope
# that it should uniquely identify the people.

# 6:4
# The same result could have been gotten this way
employee_ids <- xpathSApply(tree,'//div[@class="personContainer"]', xmlGetAttr, 'id')

# Quizz yourself: Why do you think that the second method is better?

# 6:5
# The important thing is that we now have a list of employees by id:s which
# we can loop to find all the info we need on a per-person basis:
employee_ids

### STEP 7 ###
# 7:1
# Setup to try one individual in the loop
employee_id <- employee_ids[1] 	# Used as an example entry to test one iteration of the loop

# 7:2
for(employee_id in employee_ids){
	# We can continue to query employess with further xpath questions

	# The xpaths will start to be a bit complicated. Everytime we look for
	# something, we'll want tags that are INSIDE a <div class="personContainer">
	# with the id set to employee_id.

	# 7:3
	# All xpaths should start with
	base_xpath <- paste('//div[@class="personContainer" and @id="', employee_id, '"]', sep="")

	# 7:4
	# These are the xpaths of the data we're interested in.
	# These rows will fetch the name, email, titles, and titles respectively:
	patterns <- c('//span[@class="personName"]',
			'//a[@class="mail linkableItem"]/span',
			'//span[@class="personTitle"]',
			'//a[@class="phone listableItem"]/span' )

	# 7:5
	# All need to have the base_xpath as a prefix
	patterns <- paste(base_xpath, patterns, sep="")

	# 7:6
	# Look at the xpaths of the data we'll scrape
	patterns

  # 7:7
	# One employee's data can be accessed like this, by calling xmlValue directly in xpathSApply
	xpathSApply(tree, patterns[1], xmlValue)
	xpathSApply(tree, patterns[2], xmlValue)
	xpathSApply(tree, patterns[3], xmlValue)
	xpathSApply(tree, patterns[4], xmlValue)

	# 7:8
	# sapply through the patterns to get data from all of the xpaths at once
	data <- sapply(patterns, function(x) paste(unique(xpathSApply(tree, x, xmlValue)), collapse=", ") )
	# We got a named vector back. It's easier to look at when unnamed
	unname(data)
	# Note that there are many possible types of data that can be returned by
	# xpathSApply() inside the sapply() above:
	# The xpaths may match multiple values for people that appear several
	# times with the same id but with different positions, like trle0004.
	# Some employers, like czad0003, are missing email or phone details
	# which leads to xpathSApply returning NULL.
	# NULL-values are always ok. Duplicate values are only interesting if they are
	# different. Different values are found by unique(), and pasted together into
	# a single string by paste(x, collapse="")

	# 7:10
	# Append this observation to the final output using rbind of two dataframes
	new_row <- as.data.frame(matrix(c(employee_id, data), ncol=5, nrow=1))
	df <- rbind(df, new_row)
}

# 7:11
# Adjust dataframe column-names
names(df) <- c('CAS', "name","email","titles","phone")

# 7:12
# Boom
df
