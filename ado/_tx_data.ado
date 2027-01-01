*! version 0.9.0
* The text and id variables, checked. Returns r(text) and r(id).
*   _tx_data [, text(varname)]      without text(), the variable declared by tx set
program define _tx_data, rclass
    version 17.0
    syntax [, TEXT(name)]
    local declared : char _dta[tx_text]
    local id : char _dta[tx_id]
    if "`id'" == "" {
        display as error "data are not tx set; see {help tx set}"
        exit 459
    }
    if "`text'" == "" local text `declared'
    if "`text'" == "" {
        display as error "no text variable: name one, or declare one with tx set"
        exit 459
    }
    foreach v in `text' `id' {
        capture confirm variable `v', exact
        if _rc {
            display as error "variable `v' is not in the data"
            exit 111
        }
    }
    capture confirm string variable `text'
    if _rc {
        display as error "`text' is not a string variable"
        exit 109
    }
    if "`text'" == "`id'" {
        display as error "the text variable cannot also be the identifier"
        exit 198
    }
    capture isid `id'
    if _rc {
        display as error "`id' does not identify documents: it has duplicate or missing values"
        exit 459
    }
    return local text `text'
    return local id `id'
end
