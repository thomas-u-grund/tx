*! version 0.9.0
* Hierarchical topic model: a tree of topics, general at the root.
*   tx hlda [if] [in], dtm(name) frame(name) [depth(#) generate(stub) alpha(#) gamma(#) eta(#) maxiter(#) seed(#) top(#)]
program define tx_hlda, rclass
    version 17.0
    syntax [if] [in], DTM(name) FRAME(name) [DEPTH(integer 3) GENerate(name) MAXITer(integer 500) ALpha(real 10) ///
        GAMMA(real 1) ETA(real 0.1) SEED(integer 1) TOP(integer 8) REPLACE]
    if `depth' < 2 | `depth' > 10 | `top' < 1 | `maxiter' < 1 | `alpha' <= 0 | `gamma' <= 0 | `eta' <= 0 | `seed' < 0 {
        display as error "depth() must be 2 to 10; maxiter(), alpha(), gamma(), eta() and top() positive"
        exit 198
    }
    if "`generate'" == "" local generate node
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    local made
    forvalues l = 1/`depth' {
        local made `made' `generate'`l'
    }
    forvalues l = 1/`depth' {
        local made `made' `generate'share`l'
    }
    local out
    local i 0
    foreach v of local made {
        local ++i
        if "`replace'" == "" confirm new variable `v'
        if inlist("`v'", "`text'", "`id'") {
            display as error "`v' is the text or identifier variable"
            exit 198
        }
        tempvar t`i'
        quietly generate double `t`i'' = .
        local out `out' `t`i''
    }
    marksample touse, novarlist
    _tx_core `text' `id' `out' if `touse', request(hlda) ///
        args(`"`path'"' `depth' `maxiter' "`alpha'" "`gamma'" "`eta'" `seed' `top')
    local n = `r(N)'
    local nodes = `r(N_nodes)'
    local terms = `r(N_terms)'
    tempname result
    _tx_table `result', columns(`r(columns)') widths(`r(widths)') rows(`nodes')
    capture frame drop `frame'
    frame rename `result' `frame'
    local i 0
    foreach v of local made {
        local ++i
        _tx_dropvar `v'
        rename `t`i'' `v'
    }
    forvalues l = 1/`depth' {
        label variable `generate'`l' "topic of the document's path at level `l'"
        label variable `generate'share`l' "share of the document's words at level `l'"
    }
    display as text "documents: " as result `n' as text "   words: " as result `terms' as text "   topics: " as result `nodes' ///
        as text "   (frame `frame')"
    return scalar N = `n'
    return scalar N_terms = `terms'
    return scalar N_nodes = `nodes'
end
