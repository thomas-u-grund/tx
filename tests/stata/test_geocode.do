* tx geocode with a small gazetteer in the format of GeoNames, made up for this test.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

tempname f
file open `f' using "gaz.txt", write text replace
capture program drop row
program row
    args f id name ascii other lat lon country pop
    file write `f' "`id'" _tab "`name'" _tab "`ascii'" _tab "`other'" _tab "`lat'" _tab "`lon'" _tab "P" _tab "PPL" _tab ///
        "`country'" _tab _tab _tab _tab _tab _tab "`pop'" _tab _tab "0" _tab "Europe/X" _tab "2026-01-01" _n
end
row `f' 1 "London" "London" "Londres,Londinium" 51.5 -0.12 GB 9000000
row `f' 2 "London" "London" "" 42.98 -81.23 CA 400000
row `f' 3 "Zürich" "Zurich" "Zuerich,Turicum" 47.37 8.55 CH 400000
row `f' 4 "Little Londres" "Little Londres" "Turicum" 1 2 BR 100
row `f' 5 "Londres" "Londres" "" -27.7 -67.1 AR 2000
file close `f'

clear
input str40 name int count
"London"       10
"Londres"       2
"Zurich"        3
"Zürich"        1
"the London"    1
"London's"      1
"Londinium"     1
"Turicum"       1
"Narnia"        4
""              1
end
tx geocode name, gazetteer("gaz.txt")
list, noobs
assert r(N) == 9 & r(N_found) == 8 & r(N_ambiguous) == 4
* the largest place of the name; a place's own name before another's other name
assert geo_country == "GB" & geo_n == 2 & abs(geo_lat - 51.5) < 1e-9 if inlist(name, "London", "the London", "London's")
assert geo_country == "AR" & geo_n == 1 if name == "Londres"
assert geo_name == "Zürich" & geo_n == 1 if inlist(name, "Zurich", "Zürich")
assert geo_country == "GB" if name == "Londinium"
assert geo_country == "CH" & geo_n == 2 if name == "Turicum"
assert geo_n == 0 & missing(geo_lat) if name == "Narnia"
assert missing(geo_n) if name == ""

capture tx geocode name, gazetteer("gaz.txt")
assert _rc == 110
tx geocode name in 1/2, gazetteer("gaz.txt") countries(ca) replace
assert geo_country == "CA" & geo_n == 1 in 1
assert missing(geo_n) in 3
capture tx geocode count, gazetteer("gaz.txt") replace
assert _rc != 0
capture tx geocode name, gazetteer("nothing.txt") replace
assert _rc == 601
tx geocode name, gazetteer("gaz.txt") generate(x_)
tx plot map x_lon x_lat if x_n > 0, label(name)
display "PASS test_geocode"
