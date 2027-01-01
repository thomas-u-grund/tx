*! version 0.9.0
* How much each sentence of a document is about the same as the one before, by word vectors (as LSAfun::coherence).
*   tx coherence [varname] [if] [in], vectors(frame) generate(name) [replace]
program define tx_coherence, rclass
    version 17.0
    syntax [varlist(default=none max=1)] [if] [in], VECtors(name) GENerate(name) [REPLACE]
    local textvar `varlist'
    _tx_data, text(`textvar')
    local text `r(text)'
    local id `r(id)'
    if "`replace'" == "" confirm new variable `generate'
    if inlist("`generate'", "`text'", "`id'") {
        display as error "`generate' is the text or identifier variable"
        exit 198
    }
    confirm frame `vectors'
    marksample touse, novarlist
    tempfile kept
    frame `vectors' {
        local columns v1
        local k 2
        capture confirm numeric variable v2, exact
        while !_rc {
            local columns `columns' v`k'
            local ++k
            capture confirm numeric variable v`k', exact
        }
        _tx_core word `columns', request(keepvectors) args(`"`kept'"')
    }
    tempvar value
    quietly generate double `value' = .
    _tx_core `text' `id' `value' if `touse', request(coherence) args(`"`kept'"')
    local n = `r(N)'
    _tx_dropvar `generate'
    rename `value' `generate'
    label variable `generate' "coherence of `text'"
    display as text "documents with two or more sentences: " as result `n'
    return scalar N = `n'
end
