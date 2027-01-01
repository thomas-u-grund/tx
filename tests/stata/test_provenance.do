* The record of how every stored object was made: tx describe, tx save and tx use
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str40 speech long docid str4 side
"Rents are too high for young families"  1 "a"
"We must build more homes for families"  2 "a"
"Taxes are too high for small firms"     3 "b"
"Cut taxes and firms will hire people"   4 "b"
""                                       5 "a"
"Homes and rents are what people ask"    6 ""
"Small firms pay high rents and taxes"   7 "b"
"Build homes and cut the high rents"     8 "a"
end
tx set speech, id(docid)

tx token, name(t) stopwords(english)
tx describe t
assert "`r(kind)'" == "tokens" & r(N_docs) == 8 & r(N_empty) == 1 & r(N_excluded) == 0 & r(N_missing) == 0
assert `"`r(cmdline)'"' == "tx token, name(t) stopwords(english)"
assert strpos(`"`r(effective)'"', "lower=1") & strpos(`"`r(effective)'"', "stopwords=english") & strpos(`"`r(effective)'"', "ngrams=1")
assert strpos(`"`r(resources)'"', "english stop word list")
assert "`r(seed)'" == "none" & "`r(tx_version)'" != "" & "`r(platform)'" != "" & "`r(date)'" != ""
local sig `r(signature)'
assert substr("`sig'", 1, 2) == "8:"

* the signature does not depend on the order of the data, but does on the texts
gsort -docid
tx token, name(t2) stopwords(english)
tx describe t2
assert "`r(signature)'" == "`sig'"
replace speech = "Something else" if docid == 3
tx token, name(t3) stopwords(english)
tx describe t3
assert "`r(signature)'" != "`sig'"
replace speech = "Taxes are too high for small firms" if docid == 3
sort docid

* a matrix made from tokens takes their tokenising options over, and says what it left out
tx dtm if docid < 8, name(d) tokens(t) mindocfreq(2)
tx describe d
assert r(N_docs) == 7 & r(N_excluded) == 1 & r(N_terms) > 0
assert strpos(`"`r(effective)'"', "stopwords=english") & strpos(`"`r(effective)'"', "mindocfreq=2")
assert strpos(`"`r(source1)'"', "tokens t (signature `sig'") & strpos(`"`r(source1)'"', "tx token, name(t)")
assert `"`r(cmdline)'"' == "tx dtm if docid < 8, name(d) tokens(t) mindocfreq(2)"

* quotes and a dollar sign in the command are recorded as typed
tx dtm if speech != "a \$sign, a comma", name(q)
tx describe q
mata: assert(strpos(st_global("r(cmdline)"), "sign, a comma" + char(34) + ", name(q)") > 0)

* topic model and classifier
tx lda, dtm(d) k(2) name(m) generate(topic)
assert r(k) == 2
tx describe m
* the empty text holds no word, so the model is fitted to six documents
assert "`r(kind)'" == "stm" & r(k) == 2 & r(N_docs) == 6 & r(N_excluded) == 2 & "`r(seed)'" == "1"
assert strpos(`"`r(effective)'"', "method=vem") & strpos(`"`r(effective)'"', "maxiter=1000") & strpos(`"`r(effective)'"', "tolerance=1e-4")
assert `"`r(cmdline)'"' == "tx lda, dtm(d) k(2) name(m) generate(topic)"
assert strpos(`"`r(source1)'"', "dtm d (signature")
tx stm, dtm(d) k(2) name(s) generate(st) seed(7)
assert r(k) == 2 & r(N) == 6
tx describe s
assert "`r(seed)'" == "7" & strpos(`"`r(effective)'"', "init=spectral")

encode side, generate(party)
tx dtm, name(all)
tx train party, dtm(all) name(c)
tx describe c
assert "`r(kind)'" == "clf" & r(N_classes) == 2 & r(N_missing) == 1 & r(N_docs) == 7 & "`r(method)'" == "nb"
assert strpos(`"`r(effective)'"', "smooth=1") & strpos(`"`r(effective)'"', "classvar=party")

tx dir
assert "`r(stm)'" == "m s" & "`r(clf)'" == "c"

* save and use carry the records
tx describe d
local made `"`r(date)'"'
local dsig `r(signature)'
tx save work, data replace
tx drop _all
tx use work, clear
assert `"`r(saved_cmdline)'"' == "tx save work, data replace" & "`r(saved_version)'" != ""
local whole `r(signature)'
tx describe d
assert "`r(signature)'" == "`dsig'" & `"`r(date)'"' == `"`made'"' & r(N_excluded) == 1
tx describe c
assert r(N_missing) == 1
tx describe m
assert r(k) == 2
tx describe t
assert "`r(signature)'" == "`sig'" & "`whole'" == "`sig'"

* an object with no record still works: as in a file written by an earlier version
mata: st_local("dir", st_global("TX_DIR"))
erase "`dir'/d.dtm.prov"
tx describe d
assert r(N_docs) == 7 & "`r(signature)'" == ""
tx save old, objects(d) replace
tx drop _all
tx use old
tx describe d
assert r(N_docs) == 7 & "`r(signature)'" == ""
tx freq, dtm(d)

* a record left from an earlier object of the same name is not shown for another
tx dtm, name(e)
copy "$TX_DIR/e.dtm.prov" keep.prov, replace
tx dtm, name(e) stopwords(english) replace
copy keep.prov "$TX_DIR/e.dtm.prov", replace
tx describe e
assert "`r(signature)'" == ""

* recording must not move the state by which Stata breaks ties in the user's own sorts
local ties `c(sortrngstate)'
tx token, name(tie) replace
assert "`c(sortrngstate)'" == "`ties'"

* drop removes the record with the object
tx drop e
capture confirm file "$TX_DIR/e.dtm.prov"
assert _rc == 601

display "PASS test_provenance"
