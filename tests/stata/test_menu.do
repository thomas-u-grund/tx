// tx menu and the dialog boxes: everything the menu opens is there; profile.do gets one line, once
args repo
clear all
set more off
adopath ++ "`repo'/ado"
local here "`c(pwd)'"
mkdir "`here'/personal"
sysdir set PERSONAL "`here'/personal/"
// never the profile.do of whoever runs the test: the file is named here, and holds a line of its own
global TX_PROFILE "`here'/personal/profile.do"
file open f using "`here'/personal/profile.do", write text replace
file write f "* mine: don't touch" _n `"display "a line with quotes""'
file close f

tx menu
tx menu, permanently
tx menu, permanently
file open f using "`here'/personal/profile.do", read text
local n 0
local mine 0
file read f line
while r(eof) == 0 {
    if strtrim(`"`macval(line)'"') == "capture noisily tx menu" local ++n
    if strpos(`"`macval(line)'"', "* mine") == 1 | strpos(`"`macval(line)'"', "display") == 1 local ++mine
    file read f line
}
file close f
assert `n' == 1 & `mine' == 2

// every entry of the menu has its dialog box
file open f using "`repo'/ado/tx_menu.ado", read text
local n 0
file read f line
while r(eof) == 0 {
    if regexm(`"`macval(line)'"', "db (tx_[a-z_]+)") {
        local dlg = regexs(1)
        confirm file "`repo'/ado/`dlg'.dlg"
        local ++n
    }
    file read f line
}
file close f
assert `n' >= 85

_tx_dialog tx_freq

// every value the lists of these dialog boxes offer runs
program define offered, rclass
    args repo dlg option
    tempname f
    local list
    local values
    local inside 0
    file open `f' using "`repo'/ado/`dlg'.dlg", read text
    file read `f' line
    while r(eof) == 0 {
        local line = strtrim(`"`macval(line)'"')
        if regexm(`"`line'"', "^COMBOBOX .*contents\((list_[0-9_]+)\) option\(`option'\)") local list = regexs(1)
        if `"`line'"' == "END" local inside 0
        if `inside' & !inlist(`"`line'"', "BEGIN", `""""') local values `values' `line'
        if "`list'" != "" & `"`line'"' == "LIST `list'" local inside 1
        file read `f' line
    }
    file close `f'
    if "`values'" == "" {
        display as error "no list for `option'() in `dlg'"
        exit 9
    }
    return local values `values'
end

// into a folder of this test, never the user's own
sysdir set PLUS "`here'/plus"
net install tx, from("`repo'") replace
set obs 40
generate int id = _n
generate str100 text = cond(mod(_n, 2), "taxes budget spending market growth. Jobs matter.", ///
    "health schools hospitals teachers care. Children matter.") + " " + word("alpha beta gamma delta", 1 + mod(_n, 4))
generate byte y = mod(_n, 2)
generate str20 short = word("alpha beta gamma delta", 1 + mod(_n, 4))
tx set text, id(id)
tx dtm, name(m)
offered "`repo'" tx_train method
foreach v in `r(values)' {
    tx train y, dtm(m) name(c) method(`v') replace
}
offered "`repo'" tx_train weighting
foreach v in `r(values)' {
    tx train y, dtm(m) name(c) weighting(`v') replace
}
offered "`repo'" tx_lsa weighting
foreach v in `r(values)' {
    tx lsa, dtm(m) dim(2) weighting(`v') generate(d) replace
}
offered "`repo'" tx_lda method
foreach v in `r(values)' {
    if !inlist("`v'", "seeded", "keyword") tx lda, dtm(m) k(2) method(`v') generate(t) replace
}
offered "`repo'" tx_keyness measure
foreach v in `r(values)' {
    tx keyness, dtm(m) by(y) target(1) measure(`v') frame(k) replace
}
offered "`repo'" tx_freq sort
foreach v in `r(values)' {
    tx freq, dtm(m) sort(`v') frame(fr) replace
}
offered "`repo'" tx_sim measure
foreach v in `r(values)' {
    if !inlist("`v'", "wmd", "rwmd") tx sim, dtm(m) to(1) measure(`v') generate(s) replace
}
offered "`repo'" tx_strdist method
foreach v in `r(values)' {
    tx strdist short, to("alpha") method(`v') generate(dist) replace
}
offered "`repo'" tx_exercise type
foreach v in `r(values)' {
    tx exercise text, type(`v') generate(ex) replace
}
offered "`repo'" tx_reshape unit
foreach v in `r(values)' {
    local size = cond("`v'" == "chunk", "size(3)", "")
    tx reshape text, unit(`v') frame(parts) `size' replace
}
display "PASS test_menu"
