* tx set. Run from an empty scratch folder:  stata-mp -b do <repo>/tests/stata/run.do <repo> test_set
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str30 speech long docid str3 key
"The first speech."  3 "c"
""                   1 "a"
"   "                2 "b"
end

capture noisily tx set
assert _rc == 459
capture noisily tx set speech
assert _rc == 198
capture noisily tx set docid, id(key)
assert _rc == 109

tx set speech, id(docid)
assert r(N) == 3
assert r(N_empty) == 2
assert r(N_badutf8) == 0
assert "`r(textvar)'" == "speech" & "`r(idvar)'" == "docid"
* declaring must not reorder the data
assert docid[1] == 3 & docid[3] == 2

tx set
assert r(N) == 3
tx set speech, id(key)
assert "`r(idvar)'" == "key"

* invalid UTF-8 (a Latin-1 byte)
replace speech = "caf" + char(233) in 2
tx set speech, id(docid)
assert r(N_badutf8) == 1
assert r(N_empty) == 1

* identifiers
replace docid = 3 in 2
capture noisily tx set speech, id(docid)
assert _rc == 459
replace docid = . in 2
capture noisily tx set speech, id(docid)
assert _rc == 459

* long strL text, and the declaration survives save and use
gen strL body = 5000 * "word "
tx set body, id(key)
assert r(N) == 3 & r(N_empty) == 0
tempfile f
save "`f'"
use "`f'", clear
tx set
assert "`r(textvar)'" == "body"

* a renamed variable is reported, not guessed
rename body body2
capture noisily tx set
assert _rc == 111

tx set, clear
capture noisily tx set
assert _rc == 459

* text read from files is flagged binary by Stata but is text
file open f using "doc.txt", write replace
file write f "Read from a file."
file close f
gen strL fromfile = fileread("doc.txt")
tx set fromfile, id(key)
assert r(N_empty) == 0 & r(N_badutf8) == 0
tx token, name(ff)
assert r(N_tokens) == 3 * 4

* binary strL is not text
gen strL blob = "a" + char(0) + "b"
capture noisily tx set blob, id(key)
assert _rc == 109

* no observations
drop if 1
tx set speech, id(docid)
assert r(N) == 0

display "PASS test_set"
