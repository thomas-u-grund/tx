*@ kwic
tx webuse inaugural, clear
tx token, name(w)
tx kwic "liberty", tokens(w) top(8) window(4)
*@ pattern
tx kwic "immigra*", tokens(w) top(6) window(4)
*@ phrase
tx kwic "my fellow *" if year >= 1985, tokens(w) window(3) top(6)
*@ colloc
tx collocations, tokens(w) mincount(20) top(12)
*@ dispersion
tx plot dispersion "war" "peace" "economy" if year >= 1929, tokens(w) title("Where three words occur")
graph export t05-dispersion.svg, replace
