# nJGL Hannukkah 5783 (dec 2022)
#
# This script plays a large number of rounds of dreidl to simulate
# the average number of rounds needed in a game to determine a winner.
#

library(dplyr)
library(ggplot2)

# Controll using these variables
props <- list(
    'games_per_configuration' = 10,
    # Number of games played to determine mean for each coins-player combination
    
    'games_limit_within_each_config' = 80000,
    # Upper threshold limit for number of rounds allowed within each game
    
    'variant_for_shin' = 1,
    # Typically played as 1 or 3 for the number of coins to put after shin
    
    'var_coins' = 5:13,
    # Run tests for games starting with these many coins PER PLAYER
    
    'var_players' = 3:6,
    # Run tests for games with these many players
    
    'dreidl' = c('נ', 'ג', 'ה', 'ש')
    # Classical dreidl with fours sides. When you're dried and ready...
)


# Store iteration results in this list of data frames like:
# data.frame(it=NA, players=NA, coins=NA, rounds=NA)
res <- list()
pot <- 0

# Return a named list with players and their coins at the start of a game
reset_game <- function(n_players, coins){
    pot <<- 0
    
    out = list()
    names <- c('Jonah','Sarah','Isaac','Hannah','Jacov','Raquel','Judah','Miryam','Chaim','Naomi','Josef','Delila','Ezekiel','Leah')
    df <- data.frame(name = sample(names, n_players), coins = rep(coins, n_players))
    
    (df)
}



# Make every player put one coin into the pot
action_everyone_puts_one_coin <- function(){
    pot <<- pot + nrow(players[players$coins > 0,])
    players$coins <<- players$coins - 1
}



# Sefely update `ap` (the active player) to the name of the next-in-line
# player still in possetion of at least one coin.
action_pass_dreidl_to_next_player <- function(){
    elegeble_nexts <- players$name[players$coins > 0 | players$name == ap]
    new_ap_no = which(elegeble_nexts == ap) + 1
    if(new_ap_no > length(elegeble_nexts)){new_ap_no <- 1}
    ap <<- elegeble_nexts[new_ap_no]
}


# Safely drop any bankrupt players
action_drop_broke_players <- function(){
    players <<- players[players$coins > 0,]
}



# Play one round of dreidl in the ongoing game. The game is set up by 
# reset_game() from which play_round() is repeatedly called until a
# winner emerges.
# Return nothing, changes are made to global `players` and `pot`
play_round <- function(){
    action_pass_dreidl_to_next_player()
    action_drop_broke_players()
    roll <- sample(props$dreidl, 1)
    
    # A player may start the round with 0 coins if they just put a 
    # mandatory coin in and are themselves spinning the dreidl. If they
    # don't score a ג or a ה, they will be eliminated at the end of the turn.
    
    if(roll == 'נ'){
        # נישט
    }
    if(roll == 'ג'){
        # גאַנץ
        players$coins[players$name==ap] <<- players$coins[players$name==ap] + pot
        pot <<- 0
    }
    if(roll == 'ה'){
        # האַלב
        half_of_pot = floor(pot/2)
        players$coins[players$name==ap] <<- players$coins[players$name==ap] + half_of_pot
        pot <<- pot - half_of_pot
    }
    if(roll == 'ש'){
        # שטעלן אַרײַן
        # The player puts (typically 1 or 3 coins) in, but can not put more
        # coins than their current total wealth. In a game with sheen = 3,
        # a player with 2 coins will put their coins and be eliminated:
        stake <- min(props$variant_for_shin, players$coins[players$name==ap])
        players$coins[players$name==ap] <<- players$coins[players$name==ap] - stake
        pot <<- pot + stake
    }
    
    if(pot <= 1){
        action_everyone_puts_one_coin()
    }
}


# Play a game by reseting variables of the game and playing rounds
# until there is only one player left with coins.
#
# Return the number of rounds needed to finnish the game.
play_one_game <- function(n_players=n_players, coins=coins){
    rounds = 0
    players <<- reset_game(n_players, coins)
    ap <<- players$name[1]
    while(nrow(players) > 1 && rounds < props$games_limit_within_each_config){
        play_round()
        rounds <- rounds +1
    }
    
    (rounds)
}


# Run experiment and store result in `res`
for(n_players in props$var_players){
    print(paste('Iterating through games with', n_players, 'players...'))
    for(coins in props$var_coins){
        print(paste('Iterating through games with', n_players, 'players and', coins, 'coins...'))
        for(it in 1:props$games_per_configuration){
            rounds = play_one_game(n_players=n_players, coins=coins)
            res[[length(res)+1]] <- data.frame(it=it,
                                               players=n_players,
                                               coins=coins,
                                               rounds=rounds)
        }
    }
}

# Merge data.frame in list
res <- do.call('rbind', res)

# Both a higher number of players and a higher number of initial
# coins per player are positively associated with longer games.
lin_mod <- lm(formula = rounds ~ players + coins, data = res)
summary(lin_mod)

# Descriptive statistics show longer gamers (higher number of rounds)
# for games with 1) more players and 2) more coins.
df <- res %>% group_by(players, coins) %>%
    summarise(rounds_m = mean(rounds), rounds_sd = sd(rounds))
# Plot
ggplot(df, aes(y=rounds_m, x=coins)) + 
    geom_line(aes(color=as.character(players))) +
    theme_minimal() +
    theme(legend.position = 'bottom') +
    labs(title="Rounds needed to end Dreidl game",
         subtitle="By number of players and each player's number of coins at the begining of a game",
         x="Coins per player at start", y="Rounds of play", color="Starting number of players:")

ggplot(df, aes(y=players, x=coins, fill=rounds_m)) +
    geom_tile() +
    theme_minimal() +
    theme(legend.position = 'bottom') +
    labs(title="Heatmap of rounds needed to end Dreidl game",
         subtitle="By number of players and each player's number of coins at the begining of a game",
         x="Coins per player at start", y="Number of players",
         fill="Rounds:")
