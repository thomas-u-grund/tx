* tx discourse code and import: the coding page, and reading back what it saves
args repo

clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
input str120 body str4 key int year
"Senator Lee says a carbon tax would ruin farmers." "a" 2001
"Mayor Ortiz backs the tax." "b" 2002
"It rained." "c" 2003
end
tx set body, id(key)
frame create s
frame s {
    input str4 key str20 actor str20 concept byte stance
    "a" "Lee" "carbon tax" 2
    "b" "Ortiz" "carbon tax" 1
    end
    label define st 1 "favor" 2 "against"
    label values stance st
}
tx discourse code using page.html, actors(Lee; Mayor Ortiz) concepts(carbon tax) show(year) suggest(s) coder(TG) noopen replace
assert r(N) == 3
capture noisily tx discourse code using page.html, noopen
assert _rc == 602
file open h using st.csv, write replace
file write h `""id","actor","concept","agree","quote","coder","time","length""' _n
local n1 = ustrlen(body[1])
local n2 = ustrlen(body[2])
local n3 = ustrlen(body[3])
file write h `""a","Lee","carbon tax","0","would ruin ""farmers""","TG","t","`n1'""' _n
file write h `""b","Ortiz","carbon tax","1","","TG","t","`n2'""' _n
file write h `""c","","","","","TG","","`n3'""' _n
file close h
tx discourse import using st.csv, frame(st) keep(year)
assert r(N) == 2 & r(N_none) == 1
frame st {
    list, noobs
    assert key[1] == "a" & actor[2] == "Ortiz" & agree[1] == 0 & agree[2] == 1 & year[2] == 2002
    assert strpos(quote[1], char(34) + "farmers" + char(34))
    tx discourse, actor(actor) concept(concept) agree(agree) network(conflict) frame(ties) replace
}
display "PASS test_discourse_code"
