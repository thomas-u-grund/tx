*! version 0.9.0
* Which language each document is in, from its stop words.
program define tx_language, rclass
    version 17.0
    syntax [varname(default=none string)] [if] [in], GENerate(name) [SHare(name) MINShare(real 0.05) REPLACE]
    if "`varlist'" == "" {
        _tx_data
        local varlist `r(text)'
    }
    if `minshare' < 0 | `minshare' > 1 {
        display as error "minshare() lies in [0, 1]"
        exit 198
    }
    if "`generate'" == "`share'" | "`generate'" == "`varlist'" | "`share'" == "`varlist'" {
        display as error "generate() and share() must be two new variables"
        exit 198
    }
    if "`replace'" == "" {
        confirm new variable `generate' `share'
    }
    local id : char _dta[tx_id]
    foreach v in `generate' `share' {
        if "`v'" == "`id'" | "`v'" == "`varlist'" {
            display as error "generate() and share() would overwrite the text variable or the identifier"
            exit 198
        }
    }
    marksample touse, novarlist
    tempvar code part
    quietly generate str2 `code' = ""
    quietly generate double `part' = .
    _tx_core `varlist' `code' `part' if `touse', request(language) args("`minshare'")
    local n `r(N)'
    local named `r(N_named)'
    _tx_dropvar `generate'
    rename `code' `generate'
    label variable `generate' "language of `varlist' (ISO 639-1)"
    if "`share'" != "" {
        _tx_dropvar `share'
        rename `part' `share'
        label variable `share' "share of words that are stop words of `generate'"
    }
    display as text "documents: " as result `n' as text "   with a language: " as result `named'
    return scalar N = `n'
    return scalar N_named = `named'
end
