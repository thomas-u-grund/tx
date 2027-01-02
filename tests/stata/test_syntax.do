* if and in of the commands that read stored tokens and matrices; options that would do nothing; seedwords()
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txen, from("`repo'") replace
net install txllm, from("`repo'") replace
net install txnn, from("`repo'") replace
net install txdata, from("`repo'/txdata") replace

tx webuse inaugural, clear
tx token, name(all) stopwords(english)
tx dtm, name(mall) stopwords(english) numbers(drop)
generate byte late = year >= 1945
tx token if late, name(some) stopwords(english)
tx dtm if late, name(msome) stopwords(english) numbers(drop)

* the same results from the part of all documents as from an object made of the part alone
program define compare
    args a b
    tempfile f
    frame `b' {
        quietly ds
        local vars `r(varlist)'
        sort `vars'
        quietly save `"`f'"'
    }
    frame `a' {
        sort `vars'
        cf `vars' using `"`f'"', all
    }
end

tx collocations if late, tokens(all) frame(a)
tx collocations, tokens(some) frame(b)
compare a b
tx spell if late, tokens(all) frame(a) replace
tx spell, tokens(some) frame(b) replace
compare a b
tx assoc if late, dtm(mall) support(.8) frame(a) replace
tx assoc, dtm(msome) support(.8) frame(b) replace
compare a b
tx network if late, dtm(mall) frame(a) replace
tx network, dtm(msome) frame(b) replace
compare a b
tx vectors if late, tokens(all) frame(a) dim(10) replace
tx vectors, tokens(some) frame(b) dim(10) replace
frame a: count
local n = r(N)
frame b: assert _N == `n'
frame a: assert word == _frval(b, word, _n)
tx export if late, tokens(all) frame(a) replace
tx export, tokens(some) frame(b) replace
compare a b
tx export if late, dtm(mall) frame(a) tfidf replace
tx export, dtm(msome) frame(b) tfidf replace
compare a b
tx export if late, tokens(all) generate(words)
assert words == "" if !late
assert words != "" if late
tx export in 1/3, dtm(mall) variables(v_)
egen byte none = rownonmiss(v_*)
assert none == 0 in 4/l
assert none > 0 in 1/3
drop v_* none words
tx annotate if late, tokens(all) tagger(english) frame(a) replace
quietly count if late
local n = r(N)
frame a {
    quietly levelsof docid
    assert r(r) == `n'
}
capture noisily tx collocations if year > 3000, tokens(all)
assert _rc == 2000

* options that would do nothing
capture tx strdist president party, method(lv) q(3) generate(d)
assert _rc == 198
capture tx strdist president party, method(lv) p(.2) generate(d)
assert _rc == 198
tx strdist president party, method(cosine) q(3) generate(d)
capture tx summarize, keywords sentences(2) frame(k) replace
assert _rc == 198
capture tx summarize, keywords damping(.5) frame(k) replace
assert _rc == 198
capture tx exercise speech in 1, type(ctest) gap(xx) generate(e)
assert _rc == 198
capture tx sim, dtm(mall) to(1789-Washington) top(3) generate(s)
assert _rc == 198
capture tx lda, dtm(msome) k(3) method(gibbs) tolerance(.1)
assert _rc == 198
tx vectors, tokens(all) frame(v) dim(10) replace
capture tx compose nation people, vectors(v) lambda(3)
assert _rc == 198
capture tx compose nation people, vectors(v) k(2)
assert _rc == 198
tx compose nation people, vectors(v) method(dilation) lambda(3)

* seeds() is now seedwords()
file open h using seeds.csv, write text replace
file write h "war,war" _n "economy,trade" _n
file close h
capture tx lda, dtm(msome) seeds(seeds.csv)
assert _rc == 198
tx lda, dtm(msome) seedwords(seeds.csv) replace
capture tx train, seeds(seeds.csv) dtm(msome) name(t)
assert _rc == 198
tx train, seedwords(seeds.csv) dtm(msome) name(t)

* dim() and top()
tx lsa, dtm(msome) dim(3) frame(l) replace
assert r(k) == 3
capture tx lsa, dtm(msome) k(3) replace
assert _rc == 198
tx ca, dtm(msome) frame(c) replace
capture tx ca, dtm(msome) k(2) replace
assert _rc == 198
capture tx scale, dtm(msome) high(peace) low(war) dimensions(10) generate(z)
assert _rc == 198
tx kwic "war", tokens(all) top(2)
capture tx kwic "war", tokens(all) n(2)
assert _rc == 198

* options a provider, method or action would not see
file open h using book.txt, write text replace
file write h "Is the speech about war?" _n
file close h
capture tx llm code speech, provider(ollama) model(m) codebook(book.txt) categories(yes no) effort(high) dryrun
assert _rc == 198
capture tx llm code speech, provider(openai) model(m) codebook(book.txt) categories(yes no) contextlength(100) dryrun
assert _rc == 198
capture tx llm extract speech, provider(openai) model(m) codebook(book.txt) fields(a) nofallback dryrun
assert _rc == 198
tx llm code speech in 1/2, provider(ollama) model(m) codebook(book.txt) categories(yes no) contextlength(4000) dryrun
capture tx explain speech, model(none) seed(3)
assert _rc == 198
capture tx setup none, remove replace
assert _rc == 198

display "PASS test_syntax"
