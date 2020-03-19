simple.running.mean <- function(data, width=3){
      # Create a vector with a [width] running mean of numerics in [data]
      if(!is.numeric(data)){stop(paste("Cannot calculate mean ", class(data)," data. simple.running.mean() only takes numeric arguments.",sep=""))}
      if(!is.numeric(width)){stop(paste("Unexpected '",width[1], "'. Width of running mean should be an (uneven) number.",sep=""))}
      if(width < 3){stop(paste("Running mean width should be 3 or above",sep=""))}
      
      # Calculate running mean in three steps. Initial extrapolation, core, and final extrapolation:
      tail <- round((width[1]-1)/2)
      bg <- sapply(1:(tail), function(x) mean(data[1:x+tail], na.rm=TRUE))
      rm <- sapply((1+tail):(length(data)-tail), function(x) mean(data[(x-tail):(x+tail)], na.rm=TRUE))
      nd <- sapply((length(data)-tail+1):(length(data)), function(x) mean(data[(x-tail):length(data)], rm.na=TRUE))
      c(bg,rm,nd)
}