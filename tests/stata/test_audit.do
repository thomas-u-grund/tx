* The fixes of the syntax audit of 28 December 2026
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str60 speech long docid str1 g
"Die Miete ist zu hoch und die Familien zahlen"         1 "a"
"Wir bauen mehr Wohnungen und senken die Miete"         2 "a"
"Die Steuern sind zu hoch für die kleinen Firmen"       3 "b"
"Wir senken die Steuern und die Firmen stellen ein"     4 "b"
"Die Familien suchen Wohnungen und zahlen viel Miete"   5 "a"
"Die Firmen zahlen Steuern und suchen Leute"            6 ""
end
tx set speech, id(docid)

tx dtm, name(d)
assert r(N_docs) == 6 & missing(r(N))
tx token, name(t)
assert r(N_docs) == 6 & missing(r(N))

* A2: options that would do nothing are refused
foreach o in "eta(.1)" "burnin(10)" "seedweight(.1)" {
    capture noisily tx lda, dtm(d) k(2) `o' generate(z)
    assert _rc == 198
}
capture noisily tx stm, dtm(d) k(2) eta(.1) generate(z)
assert _rc == 198
tx lda, dtm(d) k(2) method(gibbs) eta(.1) burnin(10) maxiter(20) alpha(.5) generate(z) replace
tx lda, dtm(d) k(2) al(.5) generate(z) replace

* A1 (tx topics) is in test_topics. stopwords() takes the language in any case
tx dtm, name(a) stopwords(German)
local n = r(N_terms)
tx dtm, name(b) stopwords(german)
assert r(N_terms) == `n'

* freq and keyness with if and in; missing groups are counted
tx freq, dtm(d) frame(all)
assert r(N_missing) == 0
tx freq if docid <= 6, dtm(d) frame(some)
frame all: local first = term[1] + " " + string(count[1]) + " " + string(docfreq[1])
frame some: assert term[1] + " " + string(count[1]) + " " + string(docfreq[1]) == "`first'"
frame all: local k = c(k)
frame some: assert c(k) == `k'
tx freq if g == "a", dtm(d) frame(a)
assert r(N_missing) == 3
frame a: quietly summarize docfreq
assert r(max) == 3
tx freq, dtm(d) by(g)
assert r(N_missing) == 1
tx keyness, dtm(d) by(g) target(a)
assert r(N_target) == 3 & r(N_reference) == 2 & r(N_missing) == 1
tx keyness if docid != 5, dtm(d) by(g) target(a)
assert r(N_target) == 2 & r(N_reference) == 2 & r(N_missing) == 2

* word vectors come with vectors(), and a capital finds the lower-case word
frame create v str12 word double(v1 v2)
frame post v ("miete") (1) (0)
frame post v ("steuern") (0) (1)
frame post v ("wohnungen") (.9) (.1)
frame post v ("firmen") (.1) (.9)
tx similar Miete, vectors(v) top(2)
assert strpos(`"`r(words)'"', "wohnungen")
capture noisily tx similar miete, frame(v) top(1)
assert _rc == 198
tx coherence speech, vectors(v) generate(coh)
tx coherence spee, vectors(v) generate(coh) replace
capture noisily tx coherence speech, frame(v) generate(coh) replace
assert _rc == 198
capture noisily tx analogy using q.txt, frame(v)
assert _rc == 198

file open q using q.txt, write replace
file write q "miete wohnungen steuern firmen" _n
file close q
tx analogy using q.txt, vectors(v)
assert r(N_questions) == 1 & missing(r(N))

* stored results that were missing under the usual name
tx lsa, dtm(d) dim(2) replace
matrix a = r(sv)
assert rowsof(a) == 2
capture confirm matrix r(d)
assert _rc
tx collocations, tokens(t) mincount(1)
assert r(N_collocations) > 0 & missing(r(N))
tx vectors, tokens(t) frame(w) mincount(0) dim(3) window(4) maxiter(3) method(glove)
assert r(N_dim) == 3 & missing(r(dim))
capture noisily tx vectors, tokens(t) frame(w) iterations(3) replace
assert _rc == 198

* the shortest abbreviation of an option is now the same in every command
tx kwic "Miete", tokens(t) w(2)
tx vectors, tokens(t) frame(w2) mincount(0) dim(3) w(4) method(glove) maxiter(3)

* exit codes: no text variable 459, not a string 109
preserve
char _dta[tx_text]
capture noisily tx exercise, generate(x1)
assert _rc == 459
capture noisily tx normalize, generate(x2)
assert _rc == 459
restore
capture noisily tx sentiment docid
assert _rc == 109

display "PASS test_audit"
