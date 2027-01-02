*@ dictfile
file open h using themes.csv, write replace
foreach line in "economy,econom*" "economy,job*" "economy,tax*" "economy,trade" "security,war" "security,wars" "security,defense" "security,enem*" "security,peace" "faith,god" "faith,pray*" "faith,bless*" {
    file write h "`line'" _n
}
file close h
type themes.csv
*@ star
* what would the pattern war* catch? look before you use a star
tx webuse inaugural, clear
tx token, name(w)
tx kwic "war*", tokens(w) top(500) frame(wk)
frame wk: tabulate keyword, sort
*@ count
tx webuse inaugural, clear
tx dict using themes.csv, generate(th_) proportion
list president year th_economy th_security th_faith in -6/l, noobs
*@ graph
twoway (line th_economy year) (line th_security year) (line th_faith year), legend(order(1 "economy" 2 "security" 3 "faith") rows(1) position(6)) ytitle("share of words") title("Three themes over time")
graph export t06-themes.svg, replace
*@ sentiment
tx webuse reviews, clear
tx sentiment review
list stars sent_compound review in 1/8, noobs string(60)
correlate stars sent_compound
