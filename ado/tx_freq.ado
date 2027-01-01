*! version 0.9.0
program define tx_freq, rclass
    version 17.0
    syntax [if] [in], DTM(name) [BY(varname) TOP(integer 20) SORT(string) FRAME(name) REPLACE]
    if "`sort'" == "" local sort count
    if !inlist("`sort'", "count", "docfreq") {
        display as error "sort() takes count or docfreq"
        exit 198
    }
    if `top' < 1 {
        display as error "top() must be at least 1"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'

    local restricted = `"`if'`in'"' != ""
    local n_missing 0
    if "`by'" == "" & !`restricted' {
        _tx_core, request(freq) args(`"`path'"' `sort' 0)
    }
    else {
        _tx_source `"`path'"'
        local text `r(text)'
        local id `r(id)'
        marksample touse, novarlist
        tempvar code label
        * without by(), the documents selected by if and in are one group
        if "`by'" == "" {
            quietly generate byte `code' = 1 if `touse'
            quietly generate str3 `label' = "all"
        }
        else {
            quietly egen long `code' = group(`by') if `touse'
            _tx_labels `by', generate(`label')
        }
        _tx_core `id' `text' `code' `label', request(freq) args(`"`path'"' `sort' 1)
        local n_missing `r(N_missing)'
    }
    local terms = real("`r(N_terms)'")
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'

    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    frame `result' {
        quietly generate long _pos = _n
        if "`by'" != "" quietly replace _pos = cond(group == group[_n-1], _pos[_n-1] + 1, 1)
        quietly generate byte _keep = _pos <= `top'
        format count docfreq rank %12.0fc
        if "`by'" == "" list term count docfreq rank if _keep, noobs separator(0)
        else list group term count docfreq rank if _keep, noobs sepby(group)
    }
    _tx_matrix `result', columns(count docfreq rank) keep(_keep) `=cond("`by'" == "", "", "group(group)")'
    capture confirm matrix r(table)
    if !_rc {
        tempname M
        matrix `M' = r(table)
        return matrix table = `M'
    }
    return scalar N_terms = `terms'
    if "`n_missing'" != "" return scalar N_missing = `n_missing'
    if "`by'" == "" & `restricted' frame `result': capture drop group
    if "`frame'" != "" {
        frame `result': drop _pos _keep
        capture frame drop `frame'
        frame rename `result' `frame'
    }
end
