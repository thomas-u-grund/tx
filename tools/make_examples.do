* The example datasets of tx webuse, written to a copy of the txdata repository.
*   python3 website/data/make_data.py <folder> ; Rscript website/data/inaugural.R <folder>
*   (<txdata> is the folder txdata of the tx repository; housing and housing_sample come from tools/make_housing.do)
*   then, from an empty scratch folder:  stata-mp -b do <repo>/tools/make_examples.do <repo> <folder> <txdata>
args repo data out
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
assert "`out'" != ""

program define keep_example
    args out name label
    label data `"`label'"'
    compress
    * the time of saving is left out of the label, so that a rebuild changes little
    tx save "`out'/tx_`name'", data replace
end

import delimited using "`data'/inaugural.csv", clear varnames(1) bindquotes(strict) maxquotedrows(unlimited) ///
    encoding(utf-8) stripquotes(yes)
label variable docid "year and name"
label variable year "year of the address"
label variable president "president"
label variable party "party"
label variable speech "text of the inaugural address"
note: US presidents' inaugural addresses, public domain texts, as collected in the R package quanteda.
tx set speech, id(docid)
keep_example "`out'" inaugural "Inaugural addresses of US presidents"

import delimited using "`data'/reviews.csv", clear varnames(1) encoding(utf-8)
label variable id "review"
label variable product "product"
label variable stars "stars given, 1 to 5"
label variable review "text of the review"
note: Invented for tx.
tx set review, id(id)
keep_example "`out'" reviews "Invented product reviews"

import delimited using "`data'/comments.csv", clear varnames(1) encoding(utf-8)
label variable id "comment number"
label variable comment "text of the comment"
note: Invented for tx.
tx set comment, id(id)
keep_example "`out'" comments "Invented comments to a council"

import delimited using "`data'/messages.csv", clear varnames(1) encoding(utf-8)
label variable id "message number"
label variable premium "premium customer"
label variable months "months as a customer"
label variable message "text of the message"
label variable truth "is a complaint"
label define yesno 0 "no" 1 "yes"
label values premium truth yesno
note: Simulated for tx.
tx set message, id(id)
keep_example "`out'" messages "Invented customer messages"

import delimited using "`data'/residents.csv", clear varnames(1) encoding(utf-8)
label variable id "comment number"
label variable comment "text of the comment"
note: Invented for tx.
tx set comment, id(id)
keep_example "`out'" residents "Invented comments of residents"

import delimited using "`data'/statements.csv", clear varnames(1) encoding(utf-8)
label variable actor "who spoke"
label variable claim "claim"
label variable agrees "agrees with the claim"
label variable year "year"
note: Invented for tx.
generate int id = _n, before(actor)
label variable id "statement number"
tx set claim, id(id)
keep_example "`out'" statements "Invented claims in an energy debate"

display "PASS make_examples"
exit, clear STATA
