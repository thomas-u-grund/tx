* freq, keyness, kwic, stats, dir, describe, drop, save, use, import.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str40 speech str3 key byte g
"Apple apple banana."                 "a" 1
"apple cherry"                        "b" 1
"Banana, banana; BANANA date."        "c" 2
end
label define g 1 "early" 2 "late"
label values g g
tx set speech, id(key)
tx token, name(t)
tx dtm, name(m) tokens(t)

* freq
tx freq, dtm(m) frame(f)
assert r(N_terms) == 4
matrix T = r(table)
assert rowsof(T) == 4 & T[1,1] == 4 & T[2,1] == 3 & T[1,2] == 2 & T[3,3] == 3 & T[4,3] == 3
local rows : rownames T
assert "`rows'" == "banana apple cherry date"
frame f: assert _N == 4 & term[1] == "banana" & count[1] == 4
capture noisily tx freq, dtm(m) frame(f)
assert _rc == 110
tx freq, dtm(m) frame(f) replace by(g) top(1)
matrix T = r(table)
assert rowsof(T) == 2 & T[1,1] == 3 & T[2,1] == 3
frame f: assert _N == 5 & group[1] == "early" & term[1] == "apple" & group[4] == "late" & term[4] == "banana"
tx freq, dtm(m) sort(docfreq)
matrix T = r(table)
assert T[1,3] == 1 & T[2,3] == 1
capture noisily tx freq, dtm(nothing)
assert _rc == 111
assert c(frame) == "default" & _N == 3

* keyness
tx keyness, dtm(m) by(g) target(late) frame(k)
assert r(N_target) == 1 & r(N_reference) == 2 & r(N_missing) == 0
frame k {
    assert _N == 4
    quietly summarize stat if term == "banana"
    * expected counts are below 5, so each cell moves half a count towards expectation: (|ad-bc| - N/2)
    assert reldif(r(mean), 9 * 6.5^2 / 400) < 1e-12
    assert n_target == 3 & n_reference == 1 if term == "banana"
    assert stat < 0 if term == "apple"
    assert reldif(logratio, log((3/4)/(1/5))/log(2)) < 1e-12 if term == "banana"
}
tx keyness, dtm(m) by(g) target(2) reference(1) measure(lr) mincount(3)
matrix T = r(table)
assert rowsof(T) == 2
capture noisily tx keyness, dtm(m) by(g) target(middle)
assert _rc == 198
capture noisily tx keyness, dtm(m) by(g) target(late) reference(late)
assert _rc == 198
* by() may be a string
tx keyness, dtm(m) by(key) target(c)
assert r(N_reference) == 2

* kwic
tx kwic "banana", tokens(t) frame(w)
assert r(N_matches) == 4 & r(N_docs) == 2
frame w {
    assert docid[1] == "a" & position[1] == 3 & keyword[1] == "banana" & left[1] == "Apple apple" & inlist(right[1], "", ".")
    assert docid[3] == "c" & keyword[3] == "banana" & left[3] == "Banana," & right[3] == "; BANANA date"
}
tx kwic "apple BANANA", tokens(t)
assert r(N_matches) == 1
tx kwic "ban*", tokens(t)
assert r(N_matches) == 4
tx kwic "(banana|date)", tokens(t) regex
assert r(N_matches) == 5
tx kwic "d?te", tokens(t)
assert r(N_matches) == 1
tx kwic "banana" if g == 2, tokens(t) window(1) frame(w) replace
assert r(N_matches) == 3
tx kwic "nothing", tokens(t) frame(w) replace
assert r(N_matches) == 0
tx kwic "a=b \"quoted\"", tokens(t)
assert r(N_matches) == 0
capture noisily tx kwic "(", tokens(t) regex
assert _rc == 198
tx token, name(bi) ngrams(2)
capture noisily tx kwic "x", tokens(bi)
assert _rc == 198

* stemmed tokens are searched with stemmed patterns
tx token, name(s) stem
tx kwic "apples", tokens(s)
assert r(N_matches) == 3

* a changed text is noticed
preserve
replace speech = "something else banana" in 1
capture noisily tx kwic "banana", tokens(t)
assert _rc == 459
capture noisily tx freq, dtm(m) by(g)
assert _rc == 459
capture noisily tx keyness, dtm(m) by(g) target(late)
assert _rc == 459
restore

* dir, describe, drop, save, use
tx dir
assert "`r(dtm)'" == "m" & "`r(tokens)'" == "bi s t"
tx describe m
assert r(N_docs) == 3 & r(N_terms) == 4 & "`r(kind)'" == "dtm"
tx save "my objects", objects(t m)
capture confirm file "my objects.txdta"
assert !_rc
capture noisily tx save "my objects"
assert _rc == 602
tx drop _all
tx dir
assert "`r(dtm)'`r(tokens)'" == ""
tx use "my objects"
tx freq, dtm(m)
assert r(N_terms) == 4
tx kwic "date", tokens(t)
assert r(N_matches) == 1
capture noisily tx use "my objects"
assert _rc == 110
tx use "my objects", replace
tx drop m t
capture noisily tx describe m
assert _rc == 111
capture noisily tx drop m
assert _rc == 111
* a file that is not one of ours
file open h using bad.txdta, write replace
file write h "this is not an object file"
file close h
capture noisily tx use bad
assert _rc == 498

* stats
clear
input str60 body byte id
"The cat sat on the mat. It was happy."  1
""                                       2
end
tx set body, id(id)
tx stats, words sentences syllables flesch fk ttr mattr(5)
assert r(N) == 2
assert tx_words[1] == 9 & tx_sentences[1] == 2 & tx_syllables[1] == 10
assert reldif(tx_flesch[1], 206.835 - 1.015 * 4.5 - 84.6 * 10 / 9) < 1e-12
assert reldif(tx_fk[1], .39 * 4.5 + 11.8 * 10 / 9 - 15.59) < 1e-12
assert reldif(tx_ttr[1], 8 / 9) < 1e-6 & reldif(tx_mattr[1], 24 / 25) < 1e-6
assert tx_words[2] == 0 & missing(tx_flesch[2]) & missing(tx_ttr[2])
capture noisily tx stats
assert _rc == 110
tx stats, replace
tx token, name(plain)
tx stats, tokens(plain) words sentences generate(u_)
assert u_words[1] == 9 & u_sentences[1] == 2
tx token, name(st) stem
capture noisily tx stats, tokens(st) generate(v_)
assert _rc == 198
capture confirm variable v_words
assert _rc

* import
mkdir texts
mkdir texts/more
foreach f in b a more/c {
    file open h using "texts/`f'.txt", write replace
    file write h "Text of `f'."
    file close h
}
capture noisily tx import texts
assert _rc == 4
tx import texts, clear
assert r(N) == 2 & r(N_failed) == 0 & filename[1] == "a.txt" & text[1] == "Text of a."
tx import "texts", recursive clear generate(body) idname(doc)
assert r(N) == 3 & doc[3] == "more/c.txt"
tx set body, id(doc)
tx dtm, name(imp)
assert r(N_docs) == 3
capture noisily tx import nowhere, clear
assert _rc == 601
assert _N == 3

* nothing to count is not an error
tx dtm, name(none) mindocfreq(99)
assert r(N_terms) == 0
tx freq, dtm(none) frame(empty)
assert r(N_terms) == 0
frame empty: assert _N == 0
gen byte half = _n == 1
tx freq, dtm(none) by(half)
tx keyness, dtm(none) by(half) target(1)
tx stats if _n > 99, generate(z_)
assert r(N) == 0
tx token if _n > 99, name(void)
assert r(N_docs) == 0 & r(N_tokens) == 0
tx kwic "x", tokens(void)
assert r(N_matches) == 0

* several text variables in one dataset
clear
input str30 q1 str30 q2 byte(id g)
"taxes are too high"   "more schools"        1 1
"lower taxes please"   "better schools now"  2 1
"the roads are bad"    "build more homes"    3 2
end
capture noisily tx dtm q1, name(a)
assert _rc == 459
tx set, id(id)
assert "`r(idvar)'" == "id"
tx set
capture noisily tx dtm, name(a)
assert _rc == 459
tx dtm q1, name(a)
assert "`r(textvar)'" == "q1"
tx dtm q2, name(b)
tx token q1, name(ta)
assert "`r(textvar)'" == "q1"
tx token q2, name(tb)
* each object is read back with its own variable
tx kwic "taxes", tokens(ta)
assert r(N_matches) == 2
tx kwic "schools", tokens(tb)
assert r(N_matches) == 2
tx freq, dtm(a) by(g)
tx keyness, dtm(b) by(g) target(2)
assert r(N_target) == 1
tx dtm, name(a2) tokens(ta)
assert "`r(textvar)'" == "q1"
tx dtm q1, name(a3) tokens(ta)
capture noisily tx dtm q2, name(a4) tokens(ta)
assert _rc == 198
tx stats q1, words generate(w1_)
tx stats q2, words generate(w2_)
assert w1_words[1] == 4 & w2_words[1] == 2
tx stats, tokens(tb) words generate(w3_)
assert w3_words[2] == 3
capture noisily tx stats q1, tokens(tb) words generate(w4_)
assert _rc == 198
capture noisily tx token id, name(x)
assert _rc == 109
* with a declared variable, naming another one overrides it, and objects still know their own
tx set q1, id(id)
tx token, name(d1)
tx token q2, name(d2)
tx set q2, id(id)
tx kwic "taxes", tokens(d1)
assert r(N_matches) == 2
rename q1 question1
capture noisily tx kwic "taxes", tokens(d1)
assert _rc == 111

display "PASS test_commands"
