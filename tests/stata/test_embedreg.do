* tx embedreg: a word used in two ways in two groups.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

* "bank" among water words in one group and money words in the other; the vectors separate the two
set seed 2
set obs 200
generate id = _n
generate group = mod(_n, 2)
generate age = runiform()
generate strL text = ""
forvalues i = 1/9 {
    generate w = 1 + floor(10 * runiform())
    replace text = text + " " + cond(group, "money", "water") + string(w)
    if `i' == 5 replace text = text + " bank"
    drop w
}
tx set text, id(id)
tx token, name(t)
frame create glove
frame glove {
    set obs 40
    generate word = cond(_n <= 10, "water" + string(_n), cond(_n <= 20, "money" + string(_n - 10), "other" + string(_n)))
    forvalues j = 1/6 {
        generate double v`j' = rnormal(0, .2) + (`j' == 1) * (_n <= 10) + (`j' == 2) * (_n > 10 & _n <= 20)
    }
}
tx embedreg bank, tokens(t) vectors(glove) by(group age) permutations(200) notransform frame(near) replace
assert r(N) == 200 & r(N_docs) == 200 & r(N_dim) == 6
matrix T = r(table)
assert T[1, 1] > 1 & T[1, 3] > 0 & T[1, 5] == 0
assert abs(T[2, 1]) < .1 & T[2, 5] > .01
* most of the words listed for each side are the side's own
frame near {
    count if substr(word, 1, 5) == "money" & term == "group" & at == 1
    assert r(N) >= 7
    count if substr(word, 1, 5) == "water" & term == "group" & at == 0
    assert r(N) >= 7
    count if substr(word, 1, 5) == "water" & term == "group" & at == 1
    assert r(N) == 0
}
tx embedreg bank, tokens(t) vectors(glove) by(group age) permutations(200) notransform
matrix U = r(table)
assert mreldif(T, U) < 1e-12

* without by(): the nearest words
tx embedreg bank if group, tokens(t) vectors(glove) notransform frame(near) replace
assert r(N) == 100
frame near: assert substr(word[1], 1, 5) == "money"

* with the map, which 40 words are enough to estimate in 6 dimensions
tx embedreg bank, tokens(t) vectors(glove) by(group)
assert r(N_map) > 12 & r(table)[1, 1] > 0

* several occurrences in a document: whole documents are permuted and left out unless asked otherwise
preserve
replace text = text + " bank " + cond(group, "money1 bank money2", "water1 bank water2")
tx token, name(t2)
generate speaker = "s" + string(mod(_n, 20))
tx embedreg bank, tokens(t2) vectors(glove) by(group) notransform permutations(200)
assert r(N_clust) == 200 & r(N) > 200
matrix D = r(table)
tx embedreg bank, tokens(t2) vectors(glove) by(group) notransform permutations(200) cluster(id)
assert mreldif(D, r(table)) < 1e-12
tx embedreg bank, tokens(t2) vectors(glove) by(group) notransform permutations(200) occurrences
assert r(N_clust) == r(N)
* speakers hold one group each here
tx embedreg bank, tokens(t2) vectors(glove) by(group) notransform permutations(200) cluster(speaker)
assert r(N_clust) == 20 & r(table)[1, 5] == 0
capture tx embedreg bank, tokens(t2) vectors(glove) by(age) notransform cluster(speaker)
assert _rc == 498
tx embedreg bank, tokens(t2) vectors(glove) by(age) notransform cluster(speaker) permutations(0)
assert r(table)[1, 2] < . & r(table)[1, 5] == .
capture tx embedreg bank, tokens(t2) vectors(glove) by(group) cluster(speaker) occurrences
assert _rc == 198
generate one = 1
capture tx embedreg bank, tokens(t2) vectors(glove) by(group) cluster(one)
assert _rc == 459

* random groups of speakers in documents that repeat the word, with no difference between the groups: the p-values
* by speaker are about uniform, those by occurrence are not
clear
set seed 11
set obs 300
generate id = _n
generate speaker = mod(_n, 30)
generate str20 w = ""
forvalues s = 0/29 {
    local k = 1 + floor(10 * runiform())
    quietly replace w = "money`k'" if speaker == `s'
}
generate strL text = w + " bank " + w + " bank " + w + " bank " + w
tx set text, id(id)
tx token, name(t3) replace
local hits 0
local naive 0
forvalues r = 1/40 {
    quietly bysort speaker (id): generate byte a = runiform() < .5 if _n == 1
    quietly by speaker: replace a = a[1]
    sort id
    quietly tx embedreg bank, tokens(t3) vectors(glove) by(a) notransform permutations(200) seed(`r') cluster(speaker)
    local hits = `hits' + (r(table)[1, 5] < .05)
    quietly tx embedreg bank, tokens(t3) vectors(glove) by(a) notransform permutations(200) seed(`r') occurrences
    local naive = `naive' + (r(table)[1, 5] < .05)
    drop a
}
display "p < .05 in 40 placebo splits: `hits' by speaker, `naive' by occurrence"
assert `hits' <= 6 & `naive' > 10
restore

capture tx embedreg nothere, tokens(t) vectors(glove)
assert _rc == 459
capture tx embedreg bank, tokens(t) vectors(glove) by(group group)
matrix T = r(table)
assert colsof(T) == 5 & rowsof(T) == 1
assert "$TX_ARG" == ""

* the coefficient vectors, neighbours of named covariates only, and words asked for
tx embedreg bank, tokens(t) vectors(glove) by(group age) notransform permutations(0) frame(near) replace
matrix B = r(b)
assert rowsof(B) == 3 & colsof(B) == 6
assert B[1, 1] < 0 & B[1, 2] > 0
tx embedreg bank, tokens(t) vectors(glove) by(group age) notransform permutations(0) nearvars(group) frame(near) replace
frame near: assert term == "group"
tx embedreg bank, tokens(t) vectors(glove) by(group) notransform permutations(0) compare(money1 Water1 nothere bank) ///
    frame(near) replace
frame near {
    * nothere and bank have no vector
    assert _N == 4
    assert word[1] == "money1" & word[2] == "water1" & word[3] == "money1" & word[4] == "water1"
    * group 0 uses the word among water words, group 1 among money words
    assert difference[1] < 0 & difference[2] > 0 & difference[3] > 0 & difference[4] < 0
}
capture tx embedreg bank, tokens(t) vectors(glove) by(group) nearvars(age) frame(near) replace
assert _rc == 198
capture tx embedreg bank, tokens(t) vectors(glove) by(group) nearvars(group)
assert _rc == 198
* words that occur less often are not listed
tx embedreg bank, tokens(t) vectors(glove) notransform nearmin(1000) frame(near) replace
assert r(N) == 200
frame near: assert _N == 0

* a level without the word is left out, one with a single document has no standard error
generate region = 1 + mod(_n, 4)
replace region = 9 if inrange(_n, 1, 6)
replace region = 8 if _n == 7
generate strL original = text
replace text = subinstr(text, " bank", "", .) if region == 9
tx token, name(t4)
tx embedreg bank, tokens(t4) vectors(glove) by(i.region) notransform permutations(99)
matrix R = r(table)
assert rowsof(R) == 4 & colnumb(R, "norm") == 1
assert R[rownumb(R, "8.region"), 2] == . & R[rownumb(R, "8.region"), 1] < . & R[rownumb(R, "8.region"), 5] < .
assert R[rownumb(R, "2.region"), 2] < .
tx embedreg bank, tokens(t4) vectors(glove) by(i.region) notransform permutations(99) mindocs(2)
matrix R = r(table)
assert rowsof(R) == 3 & R[1, 2] < .
* the base level with a single document takes all levels with it
replace region = 0 if region == 8
tx embedreg bank, tokens(t4) vectors(glove) by(i.region) notransform permutations(0)
matrix R = r(table)
assert R[1, 2] == . & R[rowsof(R), 2] == .

* the map is kept from one call to the next, and made again when the texts differ
tx embedreg bank, tokens(t4) vectors(glove) by(group) permutations(0)
matrix F = r(table)
replace text = original
tx embedreg bank, tokens(t) vectors(glove) by(group) permutations(0)
matrix M = r(table)
local mapped = r(N_map)
replace text = subinstr(text, " bank", "", .) if region == 9
tx embedreg bank, tokens(t4) vectors(glove) by(group) permutations(0)
assert mreldif(F, r(table)) == 0
replace text = original
tx embedreg bank, tokens(t) vectors(glove) by(group) permutations(0)
assert mreldif(M, r(table)) == 0 & r(N_map) == `mapped'

* by() constant among the documents with the word
generate other = id > 100
replace text = subinstr(text, " bank", "", .) if other
tx token, name(t5)
capture tx embedreg bank, tokens(t5) vectors(glove) by(other) notransform
assert _rc == 498
replace text = original

* tx similar leaves out rare words
tx vectors, tokens(t) frame(own) mincount(1)
tx similar money1, vectors(own) top(50)
local all = rowsof(r(similarity))
tx similar money1, vectors(own) top(50) mincount(150)
assert rowsof(r(similarity)) < `all'
capture tx similar money1, vectors(glove) mincount(2)
assert _rc == 111
display "PASS test_embedreg"
