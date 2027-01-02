*! version 0.9.0
* Association rules between the words of documents.
program define tx_assoc, rclass
    version 17.0
    syntax [if] [in], DTM(name) FRAME(name) [SUPport(real 0.1) CONFidence(real 0.8) MAXLength(integer 3) REPLACE]
    if `support' <= 0 | `support' > 1 | `confidence' < 0 | `confidence' > 1 | `maxlength' < 2 | `maxlength' > 10 {
        display as error "support() lies in (0, 1], confidence() in [0, 1] and maxlength() in 2 to 10"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    if `"`if'`in'"' != "" {
        tempfile part
        _tx_subset `if' `in', path(`"`path'"') saving(`"`part'"')
        local path `"`part'"'
    }
    _tx_core, request(assoc) args(`"`path'"' "`support'" "`confidence'" `maxlength')
    local n `r(N_rules)'
    local docs `r(N_docs)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows `r(rows)'
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    capture frame drop `frame'
    frame rename `result' `frame'
    display as text "rules: " as result `n' as text " from " as result `docs' as text " documents (frame " ///
        as result "`frame'" as text ")"
    return scalar N_rules = `n'
    return scalar N_docs = `docs'
end
