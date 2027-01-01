* The datasets housing and housing_sample of tx webuse, from the data of the book (UK Parliament, Open Parliament
* Licence v3.0; the statement is in the notes). Also declares statements. From an empty scratch folder:
*   stata-mp -b do <repo>/tools/make_housing.do <repo> <folder with housing.dta and housing_sample.dta> <repo>/txdata
args repo data out
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
assert "`out'" != ""
foreach name in housing housing_sample {
    use "`data'/`name'.dta", clear
    notes _dta: Contains Parliamentary information licensed under the Open Parliament Licence v3.0.
    tx set text, id(doc)
    compress
    tx save "`out'/tx_`name'", data replace
}
// housing is over GitHub's 100 MB a file: zipped, with the name alone inside
local here "`c(pwd)'"
quietly cd "`out'"
capture erase tx_housing.zip
zipfile tx_housing.txdta, saving(tx_housing.zip)
erase tx_housing.txdta
quietly cd "`here'"
use "`data'/housing.dta", clear
local n = _N
tx webuse set "`out'"
tx webuse statements, clear
capture tx set
if _rc {
    generate int id = _n, before(actor)
    label variable id "statement number"
    tx set claim, id(id)
    tx save "`out'/tx_statements", data replace
}
tx webuse housing, clear
assert _N == `n'
tx set
assert "`r(textvar)'" == "text" & "`r(idvar)'" == "doc"
tx webuse housing_sample, clear
assert _N == 3000
foreach name in inaugural reviews comments messages residents statements {
    tx webuse `name', clear
    tx set
    assert "`r(textvar)'" != "" & "`r(idvar)'" != ""
}
display "PASS make_housing"
exit, clear STATA
