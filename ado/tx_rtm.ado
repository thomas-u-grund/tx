*! version 0.9.0
* The relational topic model: topics of documents that link to one another.
*   tx rtm [if] [in], dtm(name) k(#) links(frame) [from(var) to(var) generate(stub) suggest(frame) ...]
program define tx_rtm, rclass
    version 17.0
    syntax [if] [in], DTM(name) K(integer) LINKs(name) [FROM(name) TO(name) GENerate(name) SUGgest(name) TOP(integer 5) ///
        MAXITer(integer 1000) ALpha(real 0) ETA(real 0.01) NEGatives(real 0) SEED(integer 1) REPLACE]
    if `k' < 2 | `k' > 500 | `top' < 1 | `maxiter' < 10 | `alpha' < 0 | `eta' <= 0 | `negatives' < 0 | `seed' < 0 {
        display as error "k() must be 2 to 500, maxiter() at least 10, top() and eta() positive, others not negative"
        exit 198
    }
    if "`from'" == "" local from from
    if "`to'" == "" local to to
    if "`generate'" == "" local generate topic
    confirm frame `links'
    _tx_frame `suggest', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    local out
    forvalues j = 1/`k' {
        if "`replace'" == "" confirm new variable `generate'`j'
        if inlist("`generate'`j'", "`text'", "`id'") {
            display as error "`generate'`j' is the text or identifier variable"
            exit 198
        }
        tempvar t`j'
        quietly generate double `t`j'' = .
        local out `out' `t`j''
    }
    tempfile kept
    frame `links': _tx_core `from' `to', request(keeplinks) args(`"`kept'"')
    marksample touse, novarlist
    local suggests = cond("`suggest'" == "", 0, 1)
    _tx_core `text' `id' `out' if `touse', request(rtm) ///
        args(`"`path'"' `"`kept'"' `k' `maxiter' "`alpha'" "`eta'" "`negatives'" `seed' `top' `suggests')
    local n = `r(N)'
    local terms = `r(N_terms)'
    local nlinks = `r(N_links)'
    local dropped = `r(N_dropped)'
    local intercept = `r(intercept)'
    tempname weight
    matrix `weight' = J(`k', 1, .)
    forvalues j = 1/`k' {
        matrix `weight'[`j', 1] = `r(weight_`j')'
        local words`j' `"`r(words_`j')'"'
    }
    if `suggests' {
        local columns `r(columns)'
        local widths `r(widths)'
        local rows = `r(rows)'
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        capture frame drop `suggest'
        frame rename `result' `suggest'
    }
    forvalues j = 1/`k' {
        _tx_dropvar `generate'`j'
        rename `t`j'' `generate'`j'
        label variable `generate'`j' `"topic `j': `words`j''"'
    }
    display as text "documents: " as result `n' as text "   words: " as result `terms' as text "   links: " as result `nlinks'
    if `dropped' display as text "(" as result `dropped' as text " links left out: a document not used, or linked to itself)"
    display as text _newline "  topic   link weight  words"
    forvalues j = 1/`k' {
        display as result %7.0f `j' %14.3f `weight'[`j', 1] `"  `words`j''"'
    }
    return scalar N = `n'
    return scalar N_terms = `terms'
    return scalar N_links = `nlinks'
    return scalar intercept = `intercept'
    return matrix weight = `weight'
end
