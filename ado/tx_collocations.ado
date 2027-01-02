*! version 0.9.0
* Pairs of words that occur next to each other more often than chance would have it.
program define tx_collocations, rclass
    version 17.0
    syntax [if] [in], TOKens(name) [MINCount(integer 5) TOP(integer 20) FRAME(name) REPLACE]
    if `mincount' < 1 | `top' < 1 {
        display as error "mincount() and top() must be at least 1"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    if `"`if'`in'"' != "" {
        tempfile part
        _tx_subset `if' `in', path(`"`path'"') saving(`"`part'"')
        local path `"`part'"'
    }
    _tx_core, request(collocations) args(`"`path'"' `mincount')
    local n = `r(N_collocations)'
    if !`n' {
        display as error "no pair of words occurs `mincount' times; lower mincount()"
        exit 2000
    }
    local columns `r(columns)'
    local widths `r(widths)'
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`n')
    frame `result' {
        format count %12.0fc
        format lambda z pmi %9.2f
        format g2 %12.2f
        format phi dpforward dpbackward %9.3f
        list term count lambda z pmi g2 phi in 1/`=min(`top', _N)', noobs separator(0)
    }
    // all nine columns do not fit a screen of 80 characters
    display as text "(delta P in both directions, dpforward and dpbackward, is in the results of frame())"
    if "`frame'" != "" {
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    return scalar N_collocations = `n'
end
