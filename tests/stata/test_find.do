* tx find, word substitution, tokens and word counts written back, and word lists grown from seeds
args repo
clear all
adopath ++ "`repo'/ado"
local os = cond(c(os) == "Windows", "windows", cond((c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1), "macos", "linux"))
adopath ++ "`repo'/plugins/`os'"
adopath ++ "`repo'/models"
set more off

set obs 6
generate key = _n
generate strL text = ""
replace text = "The refund was late. No REFUND yet!" in 1
replace text = "Refunds don't arrive; the parcel is broken" in 2
replace text = "Great service, fast delivery" in 3
replace text = "I don’t want a refund, I want a repair" in 4
replace text = "naïve café – refund refund" in 5
replace text = "" in 6
tx set text, id(key)

* counts, positions and whole words
tx find "refund*" "broken", generate(f) positions
assert f == inlist(key, 1, 2, 4, 5)
assert f_n1[1] == 2 & f_n1[2] == 1 & f_n1[3] == 0 & f_n1[5] == 2 & f_n2[2] == 1
assert f_p1[1] == 5 & f_p1[5] == ustrpos(text[5], "refund") & missing(f_p1[3])
assert r(N) == 6 & r(N_docs) == 4 & r(N_matches) == 7
tx find "refund" "broken", all
assert r(N_docs) == 0
tx find "refund*" "broken", all generate(f) replace
assert f == (key == 2)
tx find "refund", case
assert r(N_matches) == 4
tx find "refund*", without("late" "repair") generate(w)
assert w == inlist(key, 2, 5) & w_n1[1] == 2
tx find "don" "don't" "parcel is"
assert r(N_matches) == 2
capture tx find "refund", generate(f)
assert _rc == 110
capture tx find "(", regex
assert _rc == 198
tx find "refunds?\b" if key < 3, regex
assert r(N) == 2 & r(N_matches) == 3
tx find "want a (\w+)", regex frame(m) replace
frame m: assert _N == 2 & part[1] == "refund" & part[2] == "repair" & docid[1] == "4" & match[2] == "want a repair"
tx find "zzz", frame(m) replace
frame m: assert _N == 0

* substitution before stopwords and stemming
tempfile swap
file open h using "`swap'", write text replace
file write h "refunds,refund" _n "parcel,package" _n "great," _n
file close h
tx token, name(t) substitute("`swap'")
tx export, tokens(t) generate(clean)
assert clean[2] == "refund don't arrive the package is broken"
assert clean[3] == "service fast delivery" & clean[6] == ""
assert r(N) == 5
capture tx export, tokens(t) generate(clean)
assert _rc == 110

* one variable per term
tx dtm, name(m) tokens(t)
tx export, dtm(m) variables(c_)
assert c_refund[1] == 2 & c_refund[5] == 2 & c_refund[3] == 0 & c_package[2] == 1 & c_refund[6] == 0
assert "`: variable label c_refund'" == "refund"
capture tx export, dtm(m) variables(c_)
assert _rc == 110
tx export, dtm(m) variables(c_) replace
egen total = rowtotal(c_*)
assert total == wordcount(clean)
drop c_* total
* counts and tokens of a text that has changed since are not written next to it
local was = text[1]
replace text = "something else altogether" in 1
capture noisily tx export, dtm(m) variables(c_)
assert _rc == 459
capture confirm variable c_refund
assert _rc
capture tx export, tokens(t) generate(again)
assert _rc == 459
replace text = `"`was'"' in 1

* words that keep company with seed words
clear
set obs 40
generate key = _n
generate text = cond(mod(_n, 2), "the invoice charge payment was wrong today", "the parcel courier shipping box arrived today")
tx set text, id(key)
tx token, name(w) stopwords(english) replace
tempfile seeds out
file open h using "`seeds'", write text replace
file write h "category,term" _n "money,invoice" _n "post,parcel" _n
file close h
tx dictlearn, tokens(w) seedwords("`seeds'") saving("`out'") window(3) top(2) frame(x)
assert r(N_words) == 4 & r(N) == 40
frame x: assert inlist(term, "charge", "payment") if category == "money"
frame x: assert inlist(term, "courier", "shipping") if category == "post"
frame x: assert npmi > 0 & npmi <= 1
tx dict using "`out'", generate(s_) tokens(w)
assert s_money == cond(mod(key, 2), 3, 0)
capture tx dictlearn, tokens(w) seedwords("`seeds'") saving("`out'")
assert _rc == 602

* noun phrases from the tags
clear
set obs 2
generate key = _n
generate text = "The old coal power station closed, and local energy prices went up." in 1
replace text = "We are happy." in 2
tx set text, id(key)
tx token, name(w) nolower punct replace
tx annotate, tokens(w) tagger(english) nounphrases(np) frame(a) replace
assert r(N_phrases) == 2
frame np: assert phrase[1] == "old coal power station" & head[1] == "station" & words[1] == 4 & position[1] == 2
frame np: assert phrase[2] == "local energy prices" & docid[2] == 1 & sentence[2] == 1
capture tx annotate, tokens(w) nounphrases(np) replace
assert _rc == 198

display "PASS test_find"
