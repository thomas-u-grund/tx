* tx webuse, and tx save and tx use with the data
args repo
* the example data, a folder of tx
local data "`repo'/txdata"

clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

net install txdata, from("`data'") replace

tx webuse
assert `: word count `r(names)'' == 8
local all `r(names)'
foreach name of local all {
    tx webuse `name', clear
    assert _N > 0
    assert "`c(filename)'" == ""
    // every example arrives declared: a text variable and an identifier
    tx set
    assert "`r(textvar)'" != "" & "`r(idvar)'" != ""
    if substr("`name'", 1, 7) != "housing" {
        tx token, name(w) replace
        assert r(N_docs) == _N
    }
    if "`name'" == "housing" assert _N == 31166 & "`r(textvar)'" != ""
    if "`name'" == "housing_sample" assert _N == 3000
}
// the zipped one leaves the current folder and nothing else behind
local here "`c(pwd)'"
tx webuse set "`data'"
tx webuse housing, clear
assert "`c(pwd)'" == "`here'" & _N == 31166
capture confirm file tx_housing.txdta
assert _rc == 601
tx webuse set
capture noisily tx webuse nothing
assert _rc == 601
tx webuse set "`repo'/no_such_folder"
capture noisily tx webuse reviews, clear
assert _rc == 601
tx webuse set

* changed data are not thrown away
tx webuse reviews, clear
generate changed = 1
capture noisily tx webuse comments
assert _rc == 4
tx webuse comments, clear

* from a folder standing in for a server
tx webuse set "`data'"
tx webuse inaugural, clear
assert _N == 60 | _N == 59
tx webuse set

* data and objects in one file
tx webuse reviews, clear
tx token, name(t) replace
tx dtm, name(m) tokens(t)
local n = _N
generate extra = _n
tx save both, data replace
assert c(changed) == 1
tx drop _all
clear
tx use both
assert _N == `n' & extra[2] == 2
assert "`: char _dta[tx_text]'" == "review"
tx freq, dtm(m)
capture noisily tx use both, clear
assert _rc == 110
tx use both, replace clear

clear
capture noisily tx save nothing, data replace
assert _rc == 111

display "PASS test_webuse"
