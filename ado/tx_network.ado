*! version 0.9.0
* The ties of a text network, as data for nwcommands.
*   tx network, dtm(name) frame(name) [words force replace]
program define tx_network, rclass
    version 17.0
    syntax [if] [in], DTM(name) FRAME(name) [WORDS FORCE REPLACE]
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    if `"`if'`in'"' != "" {
        tempfile part
        _tx_subset `if' `in', path(`"`path'"') saving(`"`part'"')
        local path `"`part'"'
    }
    local words = "`words'" != ""
    local force = "`force'" != ""
    _tx_core, request(network) args(`"`path'"' `words' `force')
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    if !`rows' {
        if `words' display as error "no ties: no document has two words and leaves out others"
        else display as error "no ties: no two documents share a term that not every document uses"
        exit 2000
    }
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    capture frame drop `frame'
    frame rename `result' `frame'
    display as text "frame " as result "`frame'" as text ": " as result `rows' as text " ties between " ///
        as result cond(`words', "words", "documents")
    return scalar N_ties = `rows'
end
