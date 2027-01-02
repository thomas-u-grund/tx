*! version 0.9.0
* A permutation test of a two-valued covariate in the structural topic model, after stm's permutationTest.
*   tx permtest treatment [if] [in], dtm(name) k(#) [controls(varlist) reps(#) seed(#)]
program define tx_permtest, rclass
    version 17.0
    syntax varname(numeric) [if] [in], DTM(name) K(integer) [CONTrols(varlist fv numeric) REPS(integer 100) ///
        SEED(integer 1) MAXITer(integer 0)]
    if `reps' < 1 | `k' < 2 {
        display as error "reps() must be positive and k() at least 2"
        exit 198
    }
    _tx_object `dtm', kind(dtm)
    _tx_source `"`r(path)'"'
    marksample touse
    if "`controls'" != "" markout `touse' `controls'
    quietly levelsof `varlist' if `touse', local(levels)
    if `: word count `levels'' != 2 {
        display as error "`varlist' must take two values"
        exit 198
    }
    local low : word 1 of `levels'
    local high : word 2 of `levels'
    tempvar treated shuffled order
    quietly generate byte `treated' = `varlist' == `high' if `touse'
    local seedwas = c(rngstate)
    set seed `seed'
    tempname observed exceed
    matrix `exceed' = J(`k', 1, 0)
    forvalues r = 0/`reps' {
        capture drop `shuffled'
        if `r' == 0 quietly generate byte `shuffled' = `treated'
        else {
            // give the values of the treatment to the documents in a random order
            capture drop `order'
            quietly generate double `order' = runiform() if `touse'
            mata: _tx_shuffle("`treated'", "`order'", "`shuffled'", "`touse'")
        }
        tempvar stub
        local stub = substr("`stub'", 1, 20) + "_"
        if `r' == 0 local first "`stub'"
        quietly tx_stm if `touse', dtm(`dtm') k(`k') prevalence(`shuffled' `controls') maxiter(`maxiter') generate(`stub')
        if `r' == 0 local n = r(N)
        // each fit numbers its topics as it likes: pair every topic of the first fit with the one of this fit
        // whose shares go most closely with it across the documents, each used once
        local these
        local those
        forvalues j = 1/`k' {
            local these `these' `first'`j'
            local those `those' `stub'`j'
        }
        if `r' == 0 numlist "1/`k'"
        if `r' == 0 local match `r(numlist)'
        else mata: st_local("match", _tx_match("`these'", "`those'", "`touse'"))
        tempname difference
        matrix `difference' = J(`k', 1, .)
        forvalues j = 1/`k' {
            local m : word `j' of `match'
            quietly summarize `stub'`m' if `shuffled' == 1, meanonly
            local a = r(mean)
            quietly summarize `stub'`m' if `shuffled' == 0, meanonly
            matrix `difference'[`j', 1] = `a' - r(mean)
        }
        // the first fit stays: later ones are matched to it
        if `r' > 0 drop `those'
        if `r' == 0 matrix `observed' = `difference'
        else {
            forvalues j = 1/`k' {
                if abs(`difference'[`j', 1]) >= abs(`observed'[`j', 1]) - 1e-12 ///
                    matrix `exceed'[`j', 1] = `exceed'[`j', 1] + 1
            }
        }
    }
    set rngstate `seedwas'
    tempname table
    matrix `table' = J(`k', 2, .)
    display as text "documents: " as result `n' as text "   permutations: " as result `reps'
    display as text _newline "  topic  difference (`varlist' = `high' less `low')     p"
    forvalues j = 1/`k' {
        matrix `table'[`j', 1] = `observed'[`j', 1]
        matrix `table'[`j', 2] = (1 + `exceed'[`j', 1]) / (1 + `reps')
        display as result %7.0f `j' %12.4f `table'[`j', 1] %28.3f `table'[`j', 2]
    }
    matrix colnames `table' = difference p
    return scalar N = `n'
    return scalar reps = `reps'
    return matrix table = `table'
end

version 17.0
mata:
// For every column of from, the number of the column of to paired with it: the pairing, each used once, with the
// largest sum of correlations across the documents (the Hungarian method).
string scalar _tx_match(string scalar from, string scalar to, string scalar touse)
{
    real matrix both, score
    real scalar k

    k = cols(tokens(from))
    both = correlation(st_data(., tokens(from + " " + to), touse))
    score = both[|1, k + 1 \ k, 2 * k|]
    _editmissing(score, -1)
    return(invtokens(strofreal(_tx_assign(score))))
}

real rowvector _tx_assign(real matrix score)
{
    real rowvector u, v, p, way, least, used, column
    real scalar n, i, i0, j, j0, j1, delta, now

    n = rows(score)
    // position 1 of u, v, p stands for "none": row i is kept at i + 1, column j at j + 1
    u = v = p = way = J(1, n + 1, 0)
    for (i = 1; i <= n; i++) {
        p[1] = i
        j0 = 1
        least = J(1, n + 1, .)
        used = J(1, n + 1, 0)
        do {
            used[j0] = 1
            i0 = p[j0]
            delta = .
            for (j = 2; j <= n + 1; j++) {
                if (used[j]) continue
                now = -score[i0, j - 1] - u[i0 + 1] - v[j]
                if (now < least[j]) {
                    least[j] = now
                    way[j] = j0
                }
                if (least[j] < delta) {
                    delta = least[j]
                    j1 = j
                }
            }
            for (j = 1; j <= n + 1; j++) {
                if (used[j]) {
                    u[p[j] + 1] = u[p[j] + 1] + delta
                    v[j] = v[j] - delta
                }
                else least[j] = least[j] - delta
            }
            j0 = j1
        } while (p[j0] != 0)
        do {
            j1 = way[j0]
            p[j0] = p[j1]
            j0 = j1
        } while (j0 > 1)
    }
    column = J(1, n, .)
    for (j = 2; j <= n + 1; j++) column[p[j]] = j - 1
    return(column)
}

// the treatment of the documents, handed out in the order of the random numbers
void _tx_shuffle(string scalar from, string scalar order, string scalar to, string scalar touse)
{
    real colvector rows, values, key

    rows = selectindex(st_data(., touse))
    values = st_data(rows, from)
    key = st_data(rows, order)
    (void) st_addvar("byte", to)
    st_store(rows, to, values[order(key, 1)])
}
end
