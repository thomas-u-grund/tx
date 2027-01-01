* tf-idf, tx network, tx vectors and tx similar.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str60 text str3 key
"a b c a d" "1"
"x y" "2"
"a b" "3"
end
tx set text, id(key)
tx token, name(t)
tx dtm, name(m) tokens(t)

tx export, dtm(m) frame(c) tfidf
frame c {
    assert abs(tf[1] - .4) < 1e-12 & abs(idf[1] - ln(1.5)) < 1e-12 & abs(tfidf[1] - .4*ln(1.5)) < 1e-12
}
capture noisily tx export, tokens(t) frame(c) tfidf replace
assert _rc == 198

tx network, dtm(m) frame(n)
assert r(N_ties) == 1
frame n: assert from[1] == "1" & to[1] == "3" & abs(weight[1] - (.4*.5 + .2*.5)*ln(1.5)^2) < 1e-12
capture noisily tx network, dtm(m) frame(n)
assert _rc == 110
tx network, dtm(m) frame(n) words replace
assert r(N_ties) > 1

tx vectors, tokens(t) frame(v) window(4) mincount(0) dim(10)
assert r(N_words) == 4 & r(N_dim) == 4 & r(N_pairs) == 16
frame v: assert word[1] == "a" & count[1] == 3 & _N == 4
tx similar a, vectors(v) top(2)
assert "`: word 1 of `r(words)''" == "a"
matrix S = r(similarity)
assert abs(S[1,1] - 1) < 1e-9
tx similar a + b, vectors(v)
assert rowsof(r(similarity)) == 2
capture noisily tx similar zebra, vectors(v)
assert _rc == 111
capture noisily tx vectors, tokens(t) frame(w) mincount(100)
assert _rc == 2001
capture noisily tx vectors, tokens(t) frame(w) window(1)
assert _rc == 198
capture noisily tx vectors, tokens(t) frame(w) window(4) mincount(0) map
assert _rc == 2001

* a larger text: the map, and the same result on a second run
clear
set obs 300
generate key = string(_n)
generate str80 text = word("red green blue one two three", 1 + mod(_n, 3)) + " " + word("cat dog cow hen pig", 1 + mod(_n, 5)) + " " + word("oak elm ash fir yew bay box", 1 + mod(_n, 7)) + " " + word("sun moon star sky", 1 + mod(_n, 4))
tx set text, id(key)
tx token, name(t) replace
tx vectors, tokens(t) frame(v) window(3) mincount(0) dim(5) map replace
assert r(N_words) == 19
frame v: assert !missing(x, y)
frame v: mata: A = st_data(., ("x", "y", "v1"))
tx vectors, tokens(t) frame(v) window(3) mincount(0) dim(5) map replace
frame v: mata: assert(mreldif(A, st_data(., ("x", "y", "v1"))) == 0)

* word2vec and paragraph vectors on two made-up groups of words
clear
set seed 2
set obs 600
generate key = _n
generate byte g = 1 + mod(_n, 2)
generate text = ""
forvalues i = 1/8 {
    replace text = text + " " + word(cond(g == 1, "dog cat horse cow", "bread soup rice cake"), runiformint(1, 4))
}
tx set text, id(key)
tx token, name(w) replace
foreach m in cbow skipgram dm dbow {
    local extra
    if inlist("`m'", "dm", "dbow") local extra docvectors(d)
    tx vectors, tokens(w) frame(v) method(`m') dim(8) maxiter(30) sample(0) `extra' replace
    assert r(N_words) == 8 & r(N_dim) == 8
    tx similar dog, vectors(v) top(3)
    if inlist("`m'", "dm", "dbow") {
        assert !missing(d1, d8)
        quietly regress g d1-d8
        display "`m' r2 " e(r2)
        if "`m'" == "dbow" assert e(r2) > .9
        drop d1-d8
    }
}
tx vectors, tokens(w) frame(a) method(cbow) dim(4) replace
tx vectors, tokens(w) frame(b) method(cbow) dim(4) replace
frame a: local one = v1[1]
frame b: assert v1[1] == `one'
capture tx vectors, tokens(w) frame(v) method(cbow) docvectors(d) replace
assert _rc == 198
capture tx vectors, tokens(w) frame(v) rate(.1) replace
assert _rc == 198

display "PASS test_vectors"
