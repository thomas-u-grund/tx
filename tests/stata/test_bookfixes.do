* Problems found while writing the book: words with apostrophes, seed warnings under quietly, joining large groups,
* and documents outside if in tx gold sample.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txdata, from("`repo'/txdata") replace

* ---- words with an apostrophe, in the middle and at the end of a list
clear
input byte id str60 text
1 "damp awaab's residents' roof"
2 "damp awaab's residents' roof"
3 "dry roof wall"
4 "dry wall floor"
end
tx set text, id(id)
tx dtm, name(m) replace
tx similar damp, dtm(m) top(3)
local all `"`r(words)'"'
matrix S = r(similarity)
local found = 0
foreach w of local all {
    if `"`w'"' == "awaab's" local found = 1
}
local n : word count `all'
assert `found' & `n' == 3 & rowsof(S) == 3

frame create v str20 word double(v1 v2)
frame v {
    frame post v ("social") (1) (0)
    frame post v ("care") (0) (1)
    frame post v ("adult's") (.9) (.8)
    frame post v ("residents'") (.8) (.7)
    frame post v ("nhs") (.7) (.9)
    frame post v ("roof") (-1) (0)
}
log using compose.log, text replace name(c)
tx compose social care, vectors(v) top(3)
local all `"`r(neighbors)'"'
matrix S = r(similarity)
log close c
local n : word count `all'
assert rowsof(S) == 3 & `n' == 3
assert strpos(`"`all'"', "adult's") & strpos(`"`all'"', "residents'") & strpos(`"`all'"', "nhs")
mata: x = cat("compose.log")
mata: assert(sum(ustrregexm(x, "^ +adult's +0\.[0-9]+")) == 1 & sum(ustrregexm(x, "^ +nhs +0\.[0-9]+")) == 1)
tx compose adult's nhs, vectors(v) asymmetric
assert r(cosine) < .
tx compose adult's, vectors(v) top(2)
assert rowsof(r(similarity)) == 2
tx similar adult's, vectors(v) top(4)
local all `"`r(words)'"'
local n : word count `all'
assert `n' == 4
tx similar nhs, vectors(v) top(6)
local all `"`r(words)'"'
local n : word count `all'
assert `n' == 6

* ---- the warning about lost seed words names the topic, also under quietly
clear
set seed 3
set obs 80
generate id = _n
generate str244 text = ""
forvalues i = 1/12 {
    quietly replace text = text + " " + cond(mod(_n, 2), "boat", "bank") + string(1 + floor(60 * runiform()))
}
quietly replace text = text + " solitary" in 1
tx set text, id(id)
tx dtm, name(d) replace
file open h using seeds.csv, write replace
file write h "category,term" _n "wateralone,solitary" _n "money,bank1" _n "money,bank2" _n
file close h
log using seeds.log, text replace name(s)
quietly tx lda, dtm(d) seedwords(seeds.csv) residual(2) seedweight(.000001) seed(1) generate(s) replace
log close s
mata: x = invtokens(cat("seeds.log")')
mata: assert(ustrregexm(x, "no seed word of +wateralone"))

* ---- joining many long rows: the text is built once per group, not row by row
clear
set obs 6000
generate id = _n
generate byte g = _n > 3000
generate str1000 text = 999 * "a" + string(mod(_n, 10))
label variable text "speech"
tx set text, id(id)
tx reshape, by(g) frame(j) replace
assert r(N) == 2 & r(N_docs) == 6000
frame j {
    assert n_docs == 3000
    assert strlen(text) == 3000 * 1000 + 2999 * 2 in 1
    assert substr(text, 999, 5) == "a1" + char(10) + char(10) + "a"
    local l : variable label text
    assert "`l'" == "speech"
}

* ---- gold sample: documents outside if are 0 (so that "if g" selects the sample), with no probability
tx webuse messages, clear
count if _n > 500
local inside = r(N)
tx gold sample if _n > 500, n(100) generate(g) seed(1)
assert r(n) == 100 & r(N) == `inside'
count if g == 1
assert r(N) == 100
assert g == 0 in 1/500
count if g
assert r(N) == 100
assert missing(g_p) in 1/500

* ---- gold code: the command printed for the import names the file the page saves, with the coder
log using code.log, text replace name(k)
tx gold code using c.html if g, categories(yes no) coder(A) noopen replace
log close k
mata: x = invtokens(cat("code.log")', "")
mata: assert(strpos(x, "c_codes_A.csv") | strpos(x, "c_A.csv"))

* ---- tx save keeps fitted topic models
tx webuse inaugural, clear
tx dtm, name(sm) stopwords(english) numbers(drop) replace
tx lda, dtm(sm) k(4) method(gibbs) seed(1) name(topics) maxiter(50) burnin(10) replace
tx save kept, replace
local saved `r(objects)'
assert `: list posof "topics" in saved' & `: list posof "sm" in saved'
tx drop _all
tx use kept
tx dir
local stm `r(stm)'
assert "`stm'" == "topics"

display "PASS test_bookfixes"
