*! version 0.9.0
* Latent semantic analysis of a word matrix.
*   tx lsa [if] [in], dtm(name) [dim(#) generate(stub) frame(name) weighting(count|tfidf|logentropy) replace]
program define tx_lsa, rclass
    version 17.0
    syntax [if] [in], DTM(name) [DIM(integer 50) GENerate(name) FRAME(name) WEIGHTing(string) REPLACE]
    if `dim' < 1 | `dim' > 500 {
        display as error "dim() must be 1 to 500"
        exit 198
    }
    if "`weighting'" == "" local weighting logentropy
    if !inlist("`weighting'", "count", "tfidf", "logentropy") {
        display as error "weighting() is count, tfidf or logentropy"
        exit 198
    }
    local principal 0
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    if "`generate'" == "" local generate dim
    local out
    forvalues j = 1/`dim' {
        if "`replace'" == "" confirm new variable `generate'`j'
        if inlist("`generate'`j'", "`text'", "`id'") {
            display as error "`generate'`j' is the text or identifier variable"
            exit 198
        }
        tempvar t`j'
        quietly generate double `t`j'' = .
        local out `out' `t`j''
    }
    marksample touse, novarlist
    _tx_core `text' `id' `out' if `touse', request(decompose) args(`"`path'"' lsa `dim' `weighting' `principal')
    local n = `r(N)'
    local terms = `r(N_terms)'
    local used = `r(k)'
    local columns `r(columns)'
    local widths `r(widths)'
    tempname d
    matrix `d' = J(`used', 1, .)
    forvalues j = 1/`used' {
        matrix `d'[`j', 1] = `r(d_`j')'
    }
    if "`frame'" != "" {
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`terms')
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    forvalues j = 1/`dim' {
        _tx_dropvar `generate'`j'
        rename `t`j'' `generate'`j'
        label variable `generate'`j' "latent semantic dimension `j'"
    }
    display as text "documents: " as result `n' as text "   words: " as result `terms' as text "   dimensions: " as result `used'
    return scalar N = `n'
    return scalar N_terms = `terms'
    return scalar k = `used'
    return matrix sv = `d'
end
