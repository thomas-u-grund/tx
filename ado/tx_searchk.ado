*! version 0.9.0
* Fit topic models with several numbers of topics and compare them.
*   tx searchk [if] [in], dtm(name) k(numlist) [prevalence(varlist) lda method(vem|gibbs) frame(name) replace]
program define tx_searchk, rclass
    version 17.0
    syntax [if] [in], DTM(name) K(numlist integer >1 <=500) [PREValence(varlist fv numeric) LDA FRAME(name) ///
        MAXITer(integer 0) SEED(integer 1) ALpha(real 0) METHod(string) REPLACE]
    if "`lda'" == "" & "`method'`alpha'" != "0" {
        display as error "method() and alpha() need lda"
        exit 198
    }
    if "`lda'" != "" & `"`prevalence'"' != "" {
        display as error "prevalence() belongs to the structural topic model, not to lda"
        exit 198
    }
    _tx_frame `frame', `replace'
    local command stm
    local extra
    if "`lda'" != "" {
        local command lda
        if `alpha' local extra alpha(`alpha')
        if "`method'" != "" local extra `extra' method(`method')
    }
    else if `"`prevalence'"' != "" local extra prevalence(`prevalence')
    local rows : word count `k'
    tempname table
    matrix `table' = J(`rows', 7, .)
    local i 0
    display as text "  topics   held-out  perplexity  coherence  exclusivity  iterations"
    foreach n of local k {
        local ++i
        tempvar stub
        local stub = substr("`stub'", 1, 20) + "_"
        quietly tx_`command' `if' `in', dtm(`dtm') k(`n') heldout maxiter(`maxiter') seed(`seed') generate(`stub') `extra'
        tempname coherence exclusivity
        matrix `coherence' = r(coherence)
        matrix `exclusivity' = r(exclusivity)
        local held = r(heldout)
        local bound = r(bound)
        local iterations = r(iterations)
        local c 0
        local e 0
        forvalues j = 1/`n' {
            local c = `c' + `coherence'[`j', 1] / `n'
            local e = `e' + `exclusivity'[`j', 1] / `n'
            drop `stub'`j'
        }
        matrix `table'[`i', 1] = (`n', `held', exp(-`held'), `c', `e', `bound', `iterations')
        display as result %8.0f `n' %11.3f `held' %12.1f exp(-`held') %11.2f `c' %13.2f `e' %12.0f `iterations'
    }
    matrix colnames `table' = k heldout perplexity coherence exclusivity bound iterations
    display as text "higher is better, except for perplexity; then read the topics"
    if "`frame'" != "" {
        capture frame drop `frame'
        frame create `frame'
        frame `frame' {
            quietly svmat double `table', names(col)
        }
    }
    return matrix table = `table'
end
