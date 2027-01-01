*! version 0.9.0
program define tx_keyness, rclass
    version 17.0
    syntax [if] [in], DTM(name) BY(varname) TARGet(string) [REFerence(string) MEASure(string) MINCount(integer 1) ///
        TOP(integer 20) FRAME(name) REPLACE]
    if "`measure'" == "" local measure chi2
    if !inlist("`measure'", "chi2", "lr") {
        display as error "measure() takes chi2 or lr"
        exit 198
    }
    if `top' < 1 | `mincount' < 1 {
        display as error "top() and mincount() must be at least 1"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'

    tempvar label side
    _tx_labels `by', generate(`label')
    local numeric 0
    capture confirm numeric variable `by'
    if !_rc local numeric 1
    * a value may be given as its label or, for a numeric variable, as the number
    foreach which in target reference {
        local v : copy local `which'
        tempvar is_`which'
        quietly generate byte `is_`which'' = `label' == `"`macval(v)'"' & `label' != ""
        if `numeric' & !missing(real(`"`macval(v)'"')) quietly replace `is_`which'' = 1 if `by' == real(`"`macval(v)'"')
        quietly count if `is_`which''
        if !r(N) & `"`macval(v)'"' != "" {
            display as error `"no observation has `by' equal to `macval(v)'"'
            exit 198
        }
    }
    quietly generate byte `side' = 1 if `is_target'
    if `"`macval(reference)'"' == "" quietly replace `side' = 0 if !`is_target' & `label' != ""
    else {
        quietly count if `is_target' & `is_reference'
        if r(N) {
            display as error "target() and reference() are the same group"
            exit 198
        }
        quietly replace `side' = 0 if `is_reference'
    }

    * documents outside if and in are in neither group
    marksample touse, novarlist
    quietly replace `side' = . if !`touse'

    _tx_core `id' `text' `side', request(keyness) args(`"`path'"' `measure' `mincount')
    local n_target = real("`r(N_target)'")
    local n_reference = real("`r(N_reference)'")
    local n_missing = real("`r(N_missing)'")
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'

    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    display as text "target " as result `n_target' as text " documents, reference " as result `n_reference' ///
        as text ", left out " as result `n_missing' as text " (`measure')"
    frame `result' {
        quietly generate byte _keep = _n <= `top'
        format stat %12.2f
        format p %6.4f
        format logratio %8.2f
        format n_target n_reference %12.0fc
        list term stat p logratio n_target n_reference if _keep, noobs separator(0) abbreviate(12)
    }
    _tx_matrix `result', columns(stat p logratio n_target n_reference) keep(_keep)
    capture confirm matrix r(table)
    if !_rc {
        tempname M
        matrix `M' = r(table)
        return matrix table = `M'
    }
    return scalar N_target = `n_target'
    return scalar N_reference = `n_reference'
    return scalar N_missing = `n_missing'
    if "`frame'" != "" {
        frame `result': drop _keep
        capture frame drop `frame'
        frame rename `result' `frame'
    }
end
