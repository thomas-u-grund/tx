*! version 0.9.0
* Declare the text variable and the document identifier.
program define tx_set, rclass
    version 17.0
    syntax [anything(name=textvar)] [, ID(varname) CLEAR]

    if "`clear'" != "" {
        if `"`textvar'`id'"' != "" {
            display as error "tx set, clear takes no variable and no id()"
            exit 198
        }
        char _dta[tx_text]
        char _dta[tx_id]
        exit
    }

    if `"`textvar'"' == "" & "`id'" == "" {
        * report what is declared
        local textvar : char _dta[tx_text]
        local id : char _dta[tx_id]
        if "`id'" == "" {
            display as error "data are not tx set; see {help tx set}"
            exit 459
        }
        capture confirm variable `textvar' `id', exact
        if _rc {
            display as error "tx set declared `textvar' `id', which are not all in the data"
            exit 111
        }
    }
    else if `"`textvar'"' == "" {
        * the identifier alone: each command then names its text variable
    }
    else {
        if "`id'" == "" {
            display as error "option id() required"
            exit 198
        }
        unab textvar : `textvar', max(1)
        if "`textvar'" == "`id'" {
            display as error "the text variable cannot also be the identifier"
            exit 198
        }
    }

    capture isid `id'
    if _rc {
        display as error "`id' does not identify documents: it has duplicate or missing values"
        exit 459
    }
    if "`textvar'" == "" {
        char _dta[tx_text]
        char _dta[tx_id] `id'
        display as text "  document id: " as result "`id'"
        display as text "text variable: " as text "(name it on each command)"
        return local idvar "`id'"
        exit
    }

    capture confirm string variable `textvar'
    if _rc {
        display as error "`textvar' is not a string variable"
        exit 109
    }
    _tx_core `textvar', request(check)
    local n = real("`r(N)'")
    local empty = real("`r(N_empty)'")
    local bad = real("`r(N_badutf8)'")

    char _dta[tx_text] `textvar'
    char _dta[tx_id] `id'

    display as text "text variable: " as result "`textvar'"
    display as text "  document id: " as result "`id'"
    display as text "    documents: " as result `n' as text "  (blank: " as result `empty' as text ")"
    if `bad' {
        display as text "note: " as result `bad' as text " document(s) are not valid UTF-8; see {help unicode translate}"
    }

    return scalar N = `n'
    return scalar N_empty = `empty'
    return scalar N_badutf8 = `bad'
    return local textvar "`textvar'"
    return local idvar "`id'"
end
