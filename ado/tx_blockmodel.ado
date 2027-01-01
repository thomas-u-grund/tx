*! version 0.9.0
* The mixed-membership stochastic blockmodel: blocks of nodes, found from who is linked to whom.
*   tx blockmodel from to [if] [in], k(#) frame(name) [undirected options]
program define tx_blockmodel, rclass
    version 17.0
    syntax varlist(min=2 max=2) [if] [in], K(integer) FRAME(name) [REPLACE UNDIRected ALpha(real 0.1) ///
        PRIor(numlist min=2 max=2 >0) MAXITer(integer 500) STARTs(integer 5) SEED(integer 1)]
    if `k' < 2 | `k' > 50 | `alpha' <= 0 | `maxiter' < 20 | `starts' < 1 | `seed' < 0 {
        display as error "k() must be 2 to 50, maxiter() at least 20, alpha() and starts() positive, seed() not negative"
        exit 198
    }
    if "`prior'" == "" local prior 1 1
    local one : word 1 of `prior'
    local zero : word 2 of `prior'
    local directed = "`undirected'" == ""
    _tx_frame `frame', `replace'
    marksample touse, novarlist
    _tx_core `varlist' if `touse', request(blockmodel) ///
        args(`k' `maxiter' "`alpha'" "`one'" "`zero'" `directed' `starts' `seed')
    local n = `r(N)'
    local nlinks = `r(N_links)'
    local loglik = `r(loglik)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    tempname B result
    matrix `B' = J(`k', `k', .)
    local names
    forvalues a = 1/`k' {
        local names `names' block`a'
        forvalues b = 1/`k' {
            matrix `B'[`a', `b'] = `r(b_`=(`a'-1)*`k'+`b'')'
        }
    }
    matrix rownames `B' = `names'
    matrix colnames `B' = `names'
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    capture frame drop `frame'
    frame rename `result' `frame'
    display as text "nodes: " as result `n' as text "   links: " as result `nlinks' as text "   log likelihood: " as result %10.1f `loglik'
    display as text _newline "probability of a link from a block (row) to a block (column)"
    matrix list `B', noheader format(%7.3f)
    display as text _newline "shares of the blocks are in frame " as result "`frame'"
    return scalar N = `n'
    return scalar N_links = `nlinks'
    return scalar loglik = `loglik'
    return matrix B = `B'
end
