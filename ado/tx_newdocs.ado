*! version 0.9.0
* Topic proportions of documents a saved topic model did not learn from.
*   tx newdocs [if] [in], model(name) dtm(name) [generate(stub) replace]
program define tx_newdocs, rclass
    version 17.0
    syntax [if] [in], MODel(name) DTM(name) [GENerate(name) REPLACE]
    _tx_object `model', kind(stm)
    local object `"`r(path)'"'
    _tx_object `dtm', kind(dtm)
    local matrix `"`r(path)'"'
    _tx_source `"`matrix'"'
    local text `r(text)'
    local id `r(id)'
    _tx_core, request(model) args(`"`object'"')
    local k = `r(k)'
    if "`generate'" == "" local generate topic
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
    marksample touse, novarlist
    _tx_core `text' `id' `out' if `touse', request(infer) args(`"`object'"' `"`matrix'"' `c(processors)')
    local n = `r(N)'
    local known = `r(known)'
    local perplexity = `r(perplexity)'
    forvalues j = 1/`k' {
        // with replace, documents outside if and in keep what the variable held
        capture confirm numeric variable `generate'`j', exact
        if !_rc quietly replace `t`j'' = `generate'`j' if !`touse'
        _tx_dropvar `generate'`j'
        rename `t`j'' `generate'`j'
        label variable `generate'`j' "topic `j' (from model `model')"
    }
    display as text "documents: " as result `n' as text "   words the model knows: " as result %4.1f 100 * `known' ///
        as text "%   perplexity: " as result %8.1f `perplexity'
    return scalar N = `n'
    return scalar known = `known'
    return scalar perplexity = `perplexity'
end
