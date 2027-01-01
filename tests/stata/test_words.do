* tx collocations and tx similar, dtm().
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 6
generate key = string(_n)
generate text = "New York is big. New York is old." in 1
replace text = "I like New York and cheese." in 2
replace text = "cheese and wine, cheese and wine" in 3
replace text = "wine and cheese" in 4
replace text = "a new idea from York" in 5
replace text = "nothing here" in 6
tx set text, id(key)
tx token, name(w)
tx collocations, tokens(w) mincount(2) frame(c)
assert r(N_collocations) >= 3
frame c: assert count == 3 if term == "new york"
frame c: assert lambda > 0 & z > 0 & g2 > 0 if term == "new york"
* a pair whose words never occur apart: phi and delta P are 1
frame c: assert phi <= 1 + 1e-12 & dpforward <= 1 + 1e-12 & dpbackward <= 1 + 1e-12 if !missing(phi)
frame c: assert phi > 0 & dpforward > 0 & dpbackward > 0 if term == "new york"
frame c: assert term != "big new"
capture noisily tx collocations, tokens(w) mincount(99)
assert _rc == 2000

tx dtm, name(m) tokens(w)
tx similar new, dtm(m) top(3)
matrix s = r(similarity)
local first : word 1 of `r(words)'
assert "`first'" == "york" & rowsof(s) == 3
assert s[1,1] > .9
capture noisily tx similar zebra, dtm(m)
assert _rc == 111
capture noisily tx similar new york, dtm(m)
assert _rc == 198

* distances and weightings of tx sim
tx sim, dtm(m) to(1) generate(far) measure(euclidean)
assert far[1] == 0 & far[6] > 0
tx sim, dtm(m) frame(n) top(2) measure(manhattan) max(8)
frame n: assert distance <= 8 & rank <= 2
tx sim, dtm(m) frame(n) measure(hellinger) replace
frame n: assert distance >= 0 & distance <= 1
capture noisily tx sim, dtm(m) frame(n) measure(cosine) max(1) replace
assert _rc == 198
capture noisily tx sim, dtm(m) to(1) generate(x) measure(nothing)
assert _rc == 198

* feature hashing: the same totals in fewer columns
tx dtm, name(h) tokens(w) hash(8) replace
assert r(N_terms) <= 8
tx dtm, name(h2) stopwords(english) hash(1000) replace
assert r(N_terms) > 5 & r(N_terms) < 1000

* joining documents by group
generate g = cond(_n < 3, "b", "a")
tx reshape, by(g) frame(joined)
frame joined: assert _N == 2 & n_docs == 4 in 1
frame joined: assert n_docs == 2 & g == "b" in 2
frame joined: assert substr(text, 1, 8) == "New York" & strpos(text, char(10) + char(10) + "I like") in 2
frame joined: tx token, name(wj)

* word mover's distance, with vectors on a line: a is at 0, b at 1, c at 3
clear
input str10 text
"a a"
"b b"
"a c"
"c c"
"zz"
end
generate key = string(_n)
tx set text, id(key)
tx dtm, name(wm)
frame create vec str8 word double v1
frame vec {
    set obs 3
    replace word = word("a b c", _n)
    replace v1 = cond(_n == 1, 0, cond(_n == 2, 1, 3))
}
tx sim, dtm(wm) to(1) generate(d) measure(wmd) vectors(vec)
assert d[1] == 0 & abs(d[2] - 1) < 1e-6 & abs(d[3] - 1.5) < 1e-6 & abs(d[4] - 3) < 1e-6 & missing(d[5])
tx sim, dtm(wm) to(3) generate(r) measure(rwmd) vectors(vec)
assert abs(r[1] - 1.5) < 1e-6 & abs(r[2] - 1.5) < 1e-6
tx sim, dtm(wm) to(3) generate(e) measure(wmd) vectors(vec)
assert abs(e[2] - 1.5) < 1e-6 & abs(e[4] - 1.5) < 1e-6
capture noisily tx sim, dtm(wm) to(1) generate(x) measure(wmd)
assert _rc == 198

* further formulas, against hand counts: 2 sentences, 12 words, 14 syllables
clear
input str80 text
"The cat sat on the mat. The dog ran to the river."
end
generate id = 1
tx set text, id(id)
file open h using easy.txt, write replace
file write h "the cat sat on mat dog ran to" _n
file close h
tx stats, words sentences syllables msttr(6) familiar(easy.txt) measures(sentencelength wordsyllables elf linsear spache dalechallold uber)
assert tx_words == 12 & tx_sentences == 2 & tx_syllables == 13
assert abs(tx_sentencelength - 6) < 1e-6 & abs(tx_wordsyllables - 13 / 12) < 1e-6
assert abs(tx_elf - .5) < 1e-6 & abs(tx_linsear - 2) < 1e-6
assert abs(tx_spache - (.121 * 6 + .082 * 100 / 12 + .659)) < 1e-4
assert abs(tx_dalechallold - (.1579 * 100 / 12 + .0496 * 6 + 3.6365)) < 1e-4
assert abs(tx_msttr - (5 + 5) / 12) < 1e-6
capture tx stats, measures(dalechall) replace
assert _rc == 198
capture tx stats, measures(nonsense) replace
assert _rc == 198
assert "$TX_FAMILIAR" == ""

display "PASS test_words"
