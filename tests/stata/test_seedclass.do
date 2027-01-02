* tx train, seedwords(): classes from a few words each
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str60 text
"paris and the louvre by the seine"
"the louvre has a new plan"
"berlin and the bundestag"
"the bundestag passed a plan"
"seine floods the louvre"
"bundestag votes in berlin"
""
end
generate key = _n
tx set text, id(key)
tx dtm, name(m)
file open h using seeds.csv, write replace
file write h "France,paris" _n "France,seine" _n "Germany,berlin" _n "Spain,madrid" _n
file close h
tx train, seedwords(seeds.csv) dtm(m) name(s) frame(w)
assert r(N_classes) == 2 & r(N_seeded) == 4
assert r(N_terms) == 16
frame w: assert _N == 32
tx predict where, model(s) dtm(m) probability(p)
assert where == "France" if inlist(_n, 1, 2, 5)
assert where == "Germany" if inlist(_n, 3, 4, 6)
assert where == "" in 7
tx train, seedwords(geography) dtm(m) name(g) replace
tx predict code, model(g) dtm(m)
assert code == "FR" in 1
assert code == "DE" in 3
capture tx train, seedwords(seeds.csv) dtm(m) name(s) method(nb) replace
assert _rc == 198
capture tx train, dtm(m) name(s) replace
assert _rc == 100
display "PASS test_seedclass"
