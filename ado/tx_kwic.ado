*! version 0.9.0
program define tx_kwic, rclass
    version 17.0
    syntax anything(name=pattern id="pattern") [if] [in], TOKens(name) [Window(integer 5) REGex FRAME(name) ///
        TOP(integer 20) REPLACE]
    if `window' < 0 | `top' < 0 {
        display as error "window() and top() cannot be negative"
        exit 198
    }
    local pattern `macval(pattern)'
    _tx_frame `frame', `replace'
    _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    marksample touse, novarlist
    local restricted = `"`if'`in'"' != ""
    local rx = "`regex'" != ""

    global TX_ARG : copy local pattern
    capture noisily _tx_core `text' `id' if `touse', request(kwic) args(`"`path'"' `window' `rx' `restricted')
    local rc = _rc
    macro drop TX_ARG
    if `rc' exit `rc'
    local matches = real("`r(N_matches)'")
    local docs = real("`r(N_docs)'")
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'

    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    display as result `matches' as text " matches in " as result `docs' as text " documents"
    local side = max(20, floor((c(linesize) - 34) / 2))
    frame `result' {
        forvalues i = 1/`=min(`top', `rows')' {
            display as text %-12s usubstr(docid[`i'], 1, 12) " " ///
                %`side's usubstr(left[`i'], max(1, ustrlen(left[`i']) - `side' + 1), .) ///
                "  " as result keyword[`i'] as text "  " usubstr(right[`i'], 1, `side')
        }
    }
    if `rows' > `top' display as text "(first `top' shown; all are in frame() if given)"
    capture confirm numeric variable `id'
    if !_rc frame `result': quietly destring docid, replace
    return scalar N_matches = `matches'
    return scalar N_docs = `docs'
    if "`frame'" != "" {
        capture frame drop `frame'
        frame rename `result' `frame'
    }
end
