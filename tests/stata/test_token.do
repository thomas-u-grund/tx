* tx token and tx dtm. Run from an empty scratch folder:  stata-mp -b do <repo>/tests/stata/run.do <repo> test_token
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str60 speech str3 key
"The cats sat. The cat sits!"   "a"
"Dogs sit, cats don't."         "b"
""                              "c"
end

capture noisily tx token, name(t)
assert _rc == 459
tx set speech, id(key)

capture noisily tx token
assert _rc == 198
capture noisily tx token, name(t) numbers(maybe)
assert _rc == 198
capture noisily tx token, name(t) nonsense
assert _rc == 198
capture noisily tx dtm, name(m) tokens(t)
assert _rc == 111

tx token, name(t)
assert r(N_docs) == 3 & r(N_tokens) == 10
* the cats sat cat sits dogs sit don't
assert r(N_types) == 8
assert strpos("`r(options)'", "lower=1")
capture noisily tx token, name(t)
assert _rc == 110
tx token, name(t) replace punct
assert r(N_tokens) == 14

tx token, name(t) replace stopwords(english) stem
* cat sat cat sit dog sit cat
assert r(N_tokens) == 7 & r(N_types) == 4

tx dtm, name(m) tokens(t)
assert r(N_docs) == 3 & r(N_terms) == 4 & r(N_nonzero) == 6
assert reldif(r(sparsity), .5) < 1e-12
capture noisily tx dtm, name(m) tokens(t)
assert _rc == 110
capture noisily tx dtm, name(m2) tokens(t) stem
assert _rc == 198

tx dtm, name(direct) stopwords(english) stem
assert r(N_terms) == 4 & r(N_nonzero) == 6
tx dtm, name(m) tokens(t) replace mindocfreq(2)
assert r(N_terms) == 2
tx dtm, name(m) tokens(t) replace maxterms(1)
assert r(N_terms) == 1
tx dtm, name(m) tokens(t) replace mintermfreq(2) maxdocprop(.5)
assert r(N_terms) == 0
capture noisily tx dtm, name(m) replace maxdocprop(2)
assert _rc == 198

tx dtm if key != "c", name(sub) tokens(t)
assert r(N_docs) == 2
tx token in 1, name(first) ngrams(1 2)
assert r(N_docs) == 1

* a changed document cannot be combined with old tokens
replace speech = "Birds fly." in 1
capture noisily tx dtm, name(m3) tokens(t)
assert _rc == 459

* own stop word file, path with a space
file open f using "my words.txt", write replace
file write f "the" _n "birds" _n
file close f
tx token in 1, name(own) stopwords("my words.txt")
assert r(N_tokens) == 1
capture noisily tx token, name(x) stopwords(nofile.txt)
assert _rc == 601

* numeric identifiers and strL text, objects survive clear
clear
set obs 500
gen long id = _n
gen strL body = 400 * "alpha beta gamma delta epsilon "
tx set body, id(id)
tx token, name(big)
assert r(N_tokens) == 500 * 2000 & r(N_types) == 5
clear
set obs 1
gen long id = 1
gen str5 s = "x"
tx set s, id(id)
* the object is still there and remembers its variable, which these data do not have
capture noisily tx dtm, name(fromold) tokens(t)
assert _rc == 111
* with the variable but other documents, the documents are the problem
rename s speech
gen str1 key = "z"
tx set speech, id(key)
capture noisily tx dtm, name(fromold) tokens(t)
assert _rc == 459

display "PASS test_token"
