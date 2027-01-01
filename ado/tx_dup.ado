*! version 0.9.0
* Finds documents that are identical or nearly so.
*   tx dup [textvar] [if] [in], generate(newvar) [threshold(#) shingle(#) replace]
program define tx_dup, rclass
    version 17.0
    syntax [varlist(default=none max=1)] [if] [in], GENerate(name) [THReshold(real 0.9) SHIngle(integer 5) REPLACE]
    if `threshold' < .5 | `threshold' > 1 {
        display as error "threshold() must lie between 0.5 and 1"
        exit 198
    }
    if `shingle' < 1 {
        display as error "shingle() must be at least 1"
        exit 198
    }
    if "`replace'" == "" confirm new variable `generate'
    _tx_data, text(`varlist')
    local text `r(text)'
    local id `r(id)'
    if inlist("`generate'", "`text'", "`id'") {
        display as error "generate() would overwrite the text or identifier variable"
        exit 198
    }
    marksample touse, novarlist
    tempvar v
    quietly generate double `v' = .
    _tx_core `text' `id' `v' if `touse', request(dup) args(`c(processors)' `shingle' "`threshold'")
    local n = real("`r(N)'")
    local groups = real("`r(N_groups)'")
    local members = real("`r(N_duplicated)'")
    _tx_dropvar `generate'
    rename `v' `generate'
    quietly compress `generate'
    label variable `generate' "group of near-duplicate documents"
    display as result `members' as text " of " as result `n' as text " documents fall in " ///
        as result `groups' as text " groups of duplicates (from `text')"
    return scalar N = `n'
    return scalar N_groups = `groups'
    return scalar N_duplicated = `members'
end
