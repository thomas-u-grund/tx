* tx lda, method(biterm): short texts
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set seed 5
set obs 400
generate key = _n
generate byte g = 1 + mod(_n, 2)
generate text = ""
forvalues i = 1/4 {
    replace text = text + " " + word(cond(g == 1, "dog cat horse cow goat", "bread soup rice cake apple"), runiformint(1, 5))
}
replace text = "" in 400
tx set text, id(key)
tx dtm, name(m)
tx lda, dtm(m) k(2) method(biterm) alpha(1) maxiter(300) name(b)
assert r(N) == 399
generate byte said = cond(topic1 > topic2, 1, 2) if !missing(topic1)
quietly count if said == g
assert r(N) > 395 | r(N) < 4
assert abs(topic1 + topic2 - 1) < 1e-8 if _n < 400
assert missing(topic1) in 400
generate double first = topic1
tx lda, dtm(m) k(2) method(biterm) alpha(1) maxiter(300) replace
assert topic1 == first if _n < 400
* new documents get the topics by the same formula as the documents the model learnt from
tx lda, dtm(m) k(2) method(biterm) maxiter(300) generate(t) name(d) replace
tx newdocs, model(d) dtm(m) generate(n)
assert reldif(n1, t1) < 1e-10 & reldif(n2, t2) < 1e-10 if _n < 400
* also with the default alpha of 25, where the fold-in of LDA gave shares near one half for every document
assert max(n1, n2) > .9 if _n < 400 & max(t1, t2) > .9
quietly count if max(n1, n2) > .9
assert r(N) > 300
foreach bad in "heldout" "nooptimize" {
    capture tx lda, dtm(m) k(2) method(biterm) replace `bad'
    assert _rc == 198
}
capture tx stm, dtm(m) k(2) method(biterm) replace
assert _rc == 198
display "PASS test_biterm"
