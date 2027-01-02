*! version 0.9.0
* The words no English word list knows, with the closest words that are listed.
program define tx_spell, rclass
    version 17.0
    syntax [if] [in], TOKens(name) FRAME(name) [MAXCount(integer 0) DISTance(integer 2) SUGgestions(integer 1) REPLACE]
    if `maxcount' < 0 | !inlist(`distance', 1, 2) | `suggestions' < 1 | `suggestions' > 20 {
        display as error "maxcount() must not be negative, distance() is 1 or 2, suggestions() 1 to 20"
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
    _tx_core, request(spell) args(`"`path'"' `maxcount' `distance' `suggestions')
    local n `r(N_unknown)'
    local types `r(N_types)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows `r(rows)'
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    capture frame drop `frame'
    frame rename `result' `frame'
    display as text "words not listed: " as result `n' as text " of " as result `types' as text " (frame " ///
        as result "`frame'" as text ")"
    return scalar N_unknown = `n'
    return scalar N_types = `types'
end
