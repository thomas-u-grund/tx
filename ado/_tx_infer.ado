*! version 0.9.0
* Regression on a machine-coded outcome, corrected with a hand-coded sample.
*   tx ppi|dsl regress|logit machinevar [indepvars] [if] [in], gold(varname)
*       [sample(varname) probability(varname) cluster(varname) lambda(#) noconstant level(#) nocompare]
program define _tx_infer, eclass
    version 17.0
    gettoken method 0 : 0
    if replay() {
        if "`e(cmd)'" != "tx_`method'" error 301
        _tx_show `macval(0)'
        exit
    }
    local cmdline `"tx `method' `0'"'
    gettoken model 0 : 0, parse(" ,")
    if !inlist("`model'", "regress", "logit") {
        display as error "tx `method' takes regress or logit"
        exit 198
    }
    syntax varlist(numeric fv) [if] [in], GOLD(varname numeric) [SAMPle(varname numeric) ///
        PRobability(varname numeric) CLuster(varname) LAMbda(string) noCONStant Level(cilevel) noCOMpare]
    if "`method'" == "ppi" & "`probability'" != "" {
        display as error "tx ppi assumes a simple random sample; probability() belongs to tx dsl"
        exit 198
    }
    local lam -1
    if "`lambda'" != "" {
        if "`method'" != "ppi" {
            display as error "lambda() belongs to tx ppi"
            exit 198
        }
        confirm number `lambda'
        if `lambda' < 0 | `lambda' > 1 {
            display as error "lambda() must lie in [0, 1]"
            exit 198
        }
        local lam `lambda'
    }
    gettoken yhat xvars : varlist
    _fv_check_depvar `yhat'
    marksample touse
    if "`cluster'" != "" markout `touse' `cluster', strok
    * without sample() and probability(), the sample of tx gold sample is the one that was drawn
    if "`sample'" == "" & "`probability'" == "" {
        _tx_drawn `gold' `touse'
        local sample `r(sample)'
        if "`sample'" != "" display as text "(sample(`sample') assumed: these are the documents with a value of `gold')"
        else {
            display as error "warning: no sampling design is known (no sample of tx gold sample, sample()"
            display as error "or probability()). Every document is taken to have had the same chance of"
            display as error "being hand-coded. If they were not drawn that way, the results are wrong."
        }
    }
    if "`sample'" != "" markout `touse' `sample'

    tempvar labelled prob
    if "`sample'" != "" {
        capture assert inlist(`sample', 0, 1) if `touse'
        if _rc {
            display as error "sample() must be 0 or 1"
            exit 459
        }
        quietly count if `touse' & `sample' == 1 & missing(`gold')
        if r(N) {
            display as error r(N) " documents in the sample have no value of `gold': code them all, or the sample is no longer random"
            exit 459
        }
        quietly generate byte `labelled' = `sample' == 1 if `touse'
        if "`probability'" == "" {
            local probability : char `sample'[tx_prob]
            if "`probability'" != "" {
                confirm numeric variable `probability'
            }
        }
        * tx gold sample with if or in: outside them sample() is 0 and the probability missing. Such documents
        * had no chance of being drawn, so the hand codes cannot correct them: they are left out.
        local own : char `sample'[tx_prob]
        if "`probability'" != "" & "`probability'" == "`own'" {
            quietly count if `touse' & missing(`probability') & `sample' == 0
            if r(N) {
                display as text "(" r(N) " documents outside the if or in of tx gold sample are left out)"
                quietly replace `touse' = 0 if missing(`probability') & `sample' == 0
                quietly replace `labelled' = . if !`touse'
            }
        }
    }
    else {
        quietly generate byte `labelled' = !missing(`gold') if `touse'
    }
    quietly count if `touse'
    local N = r(N)
    quietly count if `touse' & `labelled' == 1
    local n = r(N)
    if `n' == 0 {
        display as error "no hand-coded documents in the estimation sample"
        exit 2000
    }
    _tx_leak `yhat' `touse' `labelled' `method'
    if "`probability'" == "" quietly generate double `prob' = `n' / `N' if `touse'
    else {
        capture assert `probability' > 0 & `probability' <= 1 if `touse'
        if _rc {
            display as error "probabilities of selection (`probability') must lie in (0, 1] for every document"
            exit 459
        }
        quietly generate double `prob' = `probability' if `touse'
        if "`method'" == "ppi" {
            quietly summarize `prob' if `touse'
            if r(max) - r(min) > 1e-8 {
                display as error "the sample was drawn with unequal probabilities: use tx dsl"
                exit 459
            }
        }
    }
    if "`model'" == "logit" {
        capture assert inlist(`gold', 0, 1) if `labelled' == 1
        if !_rc capture assert `yhat' >= 0 & `yhat' <= 1 if `touse'
        if _rc {
            display as error "logit needs hand codes 0 or 1, and machine codes between 0 and 1"
            exit 459
        }
    }

    * regressors, with factor variables expanded and redundant ones marked
    local names
    local columns
    if "`xvars'" != "" {
        _rmcoll `xvars' if `touse', expand `constant'
        local names `r(varlist)'
        local where
        local i 0
        foreach term of local names {
            local ++i
            _ms_parse_parts `term'
            if !r(omit) {
                * one term at a time: given a list, fvrevar makes its first level a new base
                fvrevar `term' if `touse'
                local columns `columns' `r(varlist)'
                local where `where' `i'
            }
        }
    }
    else local where
    if "`constant'" != "" & "`columns'" == "" {
        display as error "nothing to estimate"
        exit 102
    }

    tempvar cid
    local clusters 0
    local coded 0
    if "`cluster'" != "" {
        quietly egen long `cid' = group(`cluster') if `touse'
        quietly summarize `cid', meanonly
        local clusters = r(max)
        if `clusters' < 2 {
            display as error "cluster() needs at least two clusters in the estimation sample"
            exit 2001
        }
        tempvar tag
        quietly egen byte `tag' = tag(`cid') if `touse' & `labelled' == 1
        quietly count if `tag' == 1
        local coded = r(N)
        if `coded' < 2 {
            display as error "cluster() needs hand-coded documents in at least two clusters"
            exit 2001
        }
    }

    tempname b V bm Vm bg Vg used
    local const = "`constant'" == ""
    local total : word count `names'
    matrix `used' = J(1, 1, `lam')
    mata: _tx_estimate("`method'", "`model'", "`yhat'", "`gold'", "`columns'", "`where'", `total', `const', ///
        "`labelled'", "`prob'", "`touse'", "`b'", "`V'", "`bm'", "`Vm'", "`bg'", "`Vg'", "`used'", ///
        "`=cond("`cluster'" != "", "`cid'", "")'", `clusters')

    local full `names'
    if `const' local full `full' _cons
    foreach m in `b' `bm' `bg' {
        matrix colnames `m' = `full'
    }
    foreach m in `V' `Vm' `Vg' {
        matrix colnames `m' = `full'
        matrix rownames `m' = `full'
    }
    * with clusters, t statistics with one degree of freedom less than there are clusters, as regress. The
    * prediction-powered correction rests on the hand-coded documents, so there the clusters holding them count:
    * with all clusters, intervals are much too narrow when whole clusters were coded.
    local dof
    if `clusters' local dof dof(`=cond("`method'" == "ppi", `coded', `clusters') - 1')
    ereturn post `b' `V', esample(`touse') depname(`gold') obs(`N') `dof'
    ereturn scalar N_gold = `n'
    if "`method'" == "ppi" ereturn scalar lambda = `used'[1,1]
    ereturn matrix b_machine = `bm'
    ereturn matrix V_machine = `Vm'
    ereturn matrix b_gold = `bg'
    ereturn matrix V_gold = `Vg'
    ereturn local predict _tx_predict
    ereturn local marginsok = cond("`model'" == "logit", "default PR XB", "default XB")
    ereturn local machine `yhat'
    ereturn local model `model'
    if `clusters' {
        ereturn scalar N_clust = `clusters'
        ereturn scalar N_clust_gold = `coded'
        ereturn local clustvar `cluster'
        ereturn local vce cluster
    }
    else ereturn local vce robust
    ereturn local vcetype Robust
    ereturn local title = cond("`method'" == "ppi", "Prediction-powered", "Design-based") + ///
        cond("`model'" == "logit", " logistic regression", " linear regression")
    ereturn local cmdline `"`cmdline'"'
    ereturn local cmd tx_`method'
    _tx_show, level(`level') `compare'
end

* the variable of tx gold sample that marks exactly the hand-coded documents
program define _tx_drawn, rclass
    version 17.0
    args gold touse
    * with nothing coded at all, the caller says so
    quietly count if `touse' & !missing(`gold')
    if !r(N) exit
    local drawn
    foreach v of varlist _all {
        local p : char `v'[tx_prob]
        if "`p'" == "" continue
        local drawn `drawn' `v'
        capture confirm numeric variable `v' `p', exact
        if _rc continue
        quietly count if `touse' & (`v' == 1) != !missing(`gold')
        if r(N) continue
        quietly count if `touse' & `v' == 1
        if !r(N) continue
        return local sample `v'
        exit
    }
    if "`drawn'" != "" {
        display as error "the data hold a sample drawn by tx gold sample (`drawn'), but the documents"
        display as error "with a value of `gold' are not exactly the ones drawn: give sample() or probability()"
        exit 459
    }
end

* Refuses machine codes of a classifier that learnt from the hand codes which are to correct them:
* on those documents it has seen the answer, and the confidence intervals are far too narrow.
program define _tx_leak
    version 17.0
    args yhat touse labelled method
    local model : char `yhat'[tx_model]
    if "`model'" == "" exit
    local learnt
    foreach v of varlist _all {
        local models : char `v'[tx_trained]
        if !`: list model in models' continue
        quietly count if `touse' & `labelled' == 1 & !missing(`v')
        if r(N) local learnt `v'
    }
    if "`learnt'" == "" exit
    * a fine-tuned model whose sample was kept (tx finetune, generate()): documents that played no part are safe
    foreach v of varlist _all {
        local models : char `v'[tx_ftsample]
        if !`: list model in models' continue
        quietly count if `touse' & `labelled' == 1 & !missing(`v')
        if !r(N) exit
        display as error "`yhat' comes from a model fine-tuned on `learnt', and some of the hand-coded documents used here"
        display as error "played a part in it (`v' is not missing): tx `method' would give confidence intervals that are"
        display as error "far too narrow. Correct with hand codes of documents that tx finetune did not use (leave them out with if)"
        exit 459
    }
    * the codes predicted by cross-validation may stand in for the documents learnt from
    foreach v of varlist _all {
        local models : char `v'[tx_cvof]
        if !`: list model in models' continue
        capture confirm numeric variable `v'
        if _rc continue
        quietly count if `touse' & `labelled' == 1 & !missing(`learnt') & `yhat' != `v'
        if !r(N) exit
    }
    display as error "`yhat' was predicted by a classifier that learnt from `learnt', the hand codes of these documents;"
    display as error "tx `method' would give confidence intervals that are far too narrow. Predict the documents learnt from"
    display as error "without themselves:"
    display as error "    tx train `learnt', dtm(matrix) name(model) cv(10) cvpredict(cvp) replace"
    display as error "    drop `yhat'"
    display as error "    tx predict `yhat', model(model) dtm(matrix)"
    display as error "    replace `yhat' = cvp if !missing(`learnt')"
    exit 459
end

program define _tx_show
    version 17.0
    syntax [, Level(cilevel) noCOMpare]
    display
    display as text "`e(title)'" _col(49) "Documents     =" as result %10.0fc e(N)
    display as text "Machine codes: " as result "`e(machine)'" _col(49) as text "Hand-coded    =" as result %10.0fc e(N_gold)
    display as text "Hand codes:    " as result "`e(depvar)'" _c
    if "`e(cmd)'" == "tx_ppi" display _col(49) as text "Lambda        =" as result %10.4f e(lambda)
    else display
    if "`e(clustvar)'" != "" {
        display as text "Clusters:      " as result "`e(clustvar)'" _col(49) as text "Clusters      =" ///
            as result %10.0fc e(N_clust)
        display as text _col(49) "  hand-coded  =" as result %10.0fc e(N_clust_gold)
    }
    ereturn display, level(`level')
    if "`e(clustvar)'" != "" {
        if min(e(N_clust), e(N_clust_gold)) < 40 {
            display as text "note: with fewer than about 40 clusters (with hand codes) the intervals may be too narrow"
        }
    }
    if "`compare'" != "" exit

    * what one would have got without the correction, and from the hand-coded documents alone
    tempname b V bm Vm bg Vg
    matrix `b' = e(b)
    matrix `V' = e(V)
    matrix `bm' = e(b_machine)
    matrix `Vm' = e(V_machine)
    matrix `bg' = e(b_gold)
    matrix `Vg' = e(V_gold)
    display as text _n "Coefficient (standard error)" _col(30) "machine only" _col(48) "hand only" _col(66) "corrected"
    local names : colfullnames `b'
    local i 0
    foreach name of local names {
        local ++i
        if `V'[`i',`i'] == 0 continue
        display as text abbrev("`name'", 27) _col(30) as result %8.4f `bm'[1,`i'] " (" %6.4f sqrt(`Vm'[`i',`i']) ")" ///
            _col(48) %8.4f `bg'[1,`i'] " (" %6.4f sqrt(`Vg'[`i',`i']) ")" ///
            _col(66) %8.4f `b'[1,`i'] " (" %6.4f sqrt(`V'[`i',`i']) ")"
    }
end

version 17.0
mata:
struct _tx_data {
    real matrix X        // documents by columns
    real colvector y     // hand code (0 where there is none)
    real colvector yhat  // machine code
    real colvector id    // cluster, 1 to G; no rows without cluster()
    real scalar G        // number of clusters in all the data
}

// The sums of the rows of S by cluster (a cluster with none of the rows gives zeros).
real matrix _tx_sums(real matrix S, real colvector id, real scalar G)
{
    real matrix total
    real scalar i

    total = J(G, cols(S), 0)
    for (i = 1; i <= rows(S); i++) total[id[i], .] = total[id[i], .] + S[i, .]
    return(total)
}

// What pairs of different documents of the same cluster add to the sum over documents of a'b.
real matrix _tx_pairs(real matrix A, real matrix B, real colvector id, real scalar G)
{
    return(cross(_tx_sums(A, id, G), _tx_sums(B, id, G)) - cross(A, B))
}

real colvector _tx_mu(real colvector eta, string scalar model)
{
    return(model == "logit" ? invlogit(eta) : eta)
}

real colvector _tx_slope(real colvector mu, string scalar model)
{
    return(model == "logit" ? mu :* (1 :- mu) : J(rows(mu), 1, 1))
}

real matrix _tx_inverse(real matrix H)
{
    real matrix I

    I = invsym(H)
    if (diag0cnt(I)) {
        errprintf("the regressors are collinear among the documents used (a category may be missing from the hand-coded ones)\n")
        exit(459)
    }
    return(I)
}

// Solves sum w x (y - mu) = 0 and returns the robust variance, clustered when there are clusters in id.
void _tx_glm(real matrix X, real colvector y, real colvector w, string scalar model, real colvector id,
             real colvector b, real matrix V)
{
    real colvector mu, step, e
    real matrix bread, sums
    real scalar i, G

    b = J(cols(X), 1, 0)
    for (i = 1; i <= 100; i++) {
        mu = _tx_mu(X * b, model)
        bread = _tx_inverse(quadcross(X, w :* _tx_slope(mu, model), X))
        step = bread * quadcross(X, w, y - mu)
        b = b + step
        if (model != "logit" | max(abs(step)) < 1e-10) break
    }
    if (i > 100 | max(abs(b)) > 1e3) {
        errprintf("the logistic regression does not converge (perfect prediction?)\n")
        exit(430)
    }
    mu = _tx_mu(X * b, model)
    bread = _tx_inverse(quadcross(X, w :* _tx_slope(mu, model), X))
    e = w :* (y - mu)
    if (!rows(id)) {
        V = bread * quadcross(X, e :^ 2, X) * bread
        return
    }
    // only the clusters with a document here count (the hand-only estimate may miss some)
    sums = _tx_sums(X :* e, id, max(id))
    G = rows(uniqrows(id))
    V = G / (G - 1) * bread * quadcross(sums, sums) * bread
}

// ---- prediction-powered inference (Angelopoulos, Duchi and Zrnic, arXiv 2311.01453) ----

real scalar _tx_loss(struct _tx_data scalar L, struct _tx_data scalar U, real colvector b, real scalar lam,
                     string scalar model)
{
    real colvector eta, etau, A, Au

    eta = L.X * b
    etau = U.X * b
    if (model == "logit") {
        A = ln(1 :+ exp(-abs(eta))) + rowmax((eta, J(rows(eta), 1, 0)))
        Au = ln(1 :+ exp(-abs(etau))) + rowmax((etau, J(rows(etau), 1, 0)))
    }
    else {
        A = eta :^ 2 / 2
        Au = etau :^ 2 / 2
    }
    return(lam * mean(Au - U.yhat :* etau) - lam * mean(A - L.yhat :* eta) + mean(A - L.y :* eta))
}

real colvector _tx_ppi_point(struct _tx_data scalar L, struct _tx_data scalar U, real scalar lam,
                             string scalar model)
{
    real colvector b, g, step, mu, muu, trial
    real matrix H
    real scalar i, n, N, f, scale

    n = rows(L.X)
    N = rows(U.X)
    if (model != "logit") {
        return(_tx_inverse(quadcross(U.X, U.X)) * quadcross(U.X, lam * U.yhat) +
               _tx_inverse(quadcross(L.X, L.X)) * quadcross(L.X, L.y - lam * L.yhat))
    }
    b = J(cols(L.X), 1, 0)
    for (i = 1; i <= 200; i++) {
        mu = invlogit(L.X * b)
        muu = invlogit(U.X * b)
        g = lam * quadcross(U.X, muu - U.yhat) / N - lam * quadcross(L.X, mu - L.yhat) / n + quadcross(L.X, mu - L.y) / n
        H = lam * quadcross(U.X, muu :* (1 :- muu), U.X) / N + (1 - lam) * quadcross(L.X, mu :* (1 :- mu), L.X) / n
        // with a weight on the machine codes the two curvature terms of the hand-coded sample cancel in part
        step = _tx_inverse(H) * g
        f = _tx_loss(L, U, b, lam, model)
        scale = 1
        trial = b - step
        while (_tx_loss(L, U, trial, lam, model) > f + 1e-12 & scale > 1e-8) {
            scale = scale / 2
            trial = b - scale * step
        }
        b = trial
        if (max(abs(scale * step)) < 1e-10) break
    }
    if (i > 200 | max(abs(b)) > 1e3) {
        errprintf("the corrected logistic regression does not converge; more hand-coded documents are needed\n")
        exit(430)
    }
    return(b)
}

// Per-document scores at b, and the inverse of the pooled curvature.
void _tx_scores(struct _tx_data scalar L, struct _tx_data scalar U, real colvector b, string scalar model,
                real matrix g, real matrix gh, real matrix gu, real matrix inverse)
{
    real colvector mu, muu

    mu = _tx_mu(L.X * b, model)
    muu = _tx_mu(U.X * b, model)
    g = L.X :* (mu - L.y)
    gh = L.X :* (mu - L.yhat)
    gu = U.X :* (muu - U.yhat)
    inverse = _tx_inverse((quadcross(U.X, _tx_slope(muu, model), U.X) + quadcross(L.X, _tx_slope(mu, model), L.X)) /
                          (rows(L.X) + rows(U.X)))
}

// The weight that minimizes the trace of the variance (Angelopoulos, Duchi and Zrnic). With clusters the two
// variances in it also hold the covariances of documents of the same cluster, hand-coded or not (the weight of
// Cluster-Robust PPI++, arXiv 2610.09601).
real scalar _tx_best_lambda(real matrix g, real matrix gh, real matrix gu, real matrix inverse,
                            struct _tx_data scalar L, struct _tx_data scalar U)
{
    real matrix cg, ch, cross_, spread, one, two, pairs, A, B
    real colvector id
    real rowvector m
    real scalar n, N, lam

    n = rows(g)
    N = rows(gu)
    cg = g :- mean(g)
    ch = gh :- mean(gh)
    cross_ = (cross(cg, ch) + cross(ch, cg)) / n
    spread = variance(gh \ gu)
    if (!rows(L.id)) {
        lam = trace(inverse * cross_ * inverse) / (2 * (1 + n / N) * trace(inverse * spread * inverse))
    }
    else {
        // the moment is the sum of A - lambda B over the documents, hand-coded ones first
        m = mean(gh \ gu)
        A = (g :- mean(g)) / n \ J(N, cols(g), 0)
        B = (gh :- m) / n \ (gu :- m) / (-N)
        id = L.id \ U.id
        pairs = _tx_pairs(A, B, id, L.G)
        one = cross_ / (2 * n) + (pairs + pairs') / 2
        two = spread * (1 / n + 1 / N) + _tx_pairs(B, B, id, L.G)
        lam = trace(inverse * one * inverse) / trace(inverse * two * inverse)
        if (trace(inverse * two * inverse) <= 0 | missing(lam)) lam = 0
    }
    return(lam < 0 ? 0 : (lam > 1 ? 1 : lam))
}

void _tx_ppi(struct _tx_data scalar L, struct _tx_data scalar U, string scalar model, real scalar lam,
             real colvector b, real matrix V)
{
    real matrix g, gh, gu, inverse, middle, psi
    real colvector start
    real scalar first, G

    g = gh = gu = inverse = .
    if (lam < 0) {
        // the same steps as ppi_py takes for its confidence interval
        start = _tx_ppi_point(L, U, 1, model)
        _tx_scores(L, U, start, model, g, gh, gu, inverse)
        first = _tx_best_lambda(g, gh, gu, inverse, L, U)
        b = _tx_ppi_point(L, U, first, model)
        _tx_scores(L, U, b, model, g, gh, gu, inverse)
        lam = _tx_best_lambda(g, gh, gu, inverse, L, U)
    }
    b = _tx_ppi_point(L, U, lam, model)
    _tx_scores(L, U, b, model, g, gh, gu, inverse)
    middle = rows(g) / rows(gu) * variance(lam * gu) + variance(g - lam * gh)
    V = inverse * middle * inverse / rows(g)
    if (!rows(L.id)) return
    // clusters: add the covariances of documents of the same cluster, also of a hand-coded one and one that
    // is not (they share a cluster, so the two parts of the estimator are not independent)
    psi = ((g - lam * gh) :- mean(g - lam * gh)) / rows(g) \ (lam * gu :- mean(lam * gu)) / rows(gu)
    middle = middle / rows(g) + _tx_pairs(psi, psi, L.id \ U.id, L.G)
    // the small-sample factor counts the clusters that hold hand-coded documents
    G = rows(uniqrows(L.id))
    V = G / (G - 1) * inverse * middle * inverse
}

// Places the estimates among all the names; omitted ones stay zero.
void _tx_post(string scalar bname, string scalar Vname, real colvector b, real matrix V,
              real rowvector where, real scalar total, real scalar constant)
{
    real rowvector full_b, at
    real matrix full_V

    at = where
    if (constant) at = at, total + 1
    full_b = J(1, total + constant, 0)
    full_V = J(total + constant, total + constant, 0)
    full_b[at] = b'
    full_V[at, at] = (V + V') / 2
    st_matrix(bname, full_b)
    st_matrix(Vname, full_V)
}

void _tx_estimate(string scalar method, string scalar model, string scalar yhatv, string scalar goldv,
                  string scalar columns, string scalar positions, real scalar total, real scalar constant,
                  string scalar labv, string scalar probv, string scalar touse, string scalar bn,
                  string scalar Vn, string scalar bmn, string scalar Vmn, string scalar bgn, string scalar Vgn,
                  string scalar lamn, string scalar clusterv, real scalar clusters)
{
    struct _tx_data scalar all, L, U
    real colvector labelled, prob, at, rest, b, pseudo
    real matrix V
    real rowvector where
    real scalar lam, n

    all.yhat = st_data(., yhatv, touse)
    n = rows(all.yhat)
    all.X = columns != "" ? st_data(., tokens(columns), touse) : J(n, 0, .)
    if (constant) all.X = all.X, J(n, 1, 1)
    all.y = editmissing(st_data(., goldv, touse), 0)
    labelled = st_data(., labv, touse)
    prob = st_data(., probv, touse)
    all.id = clusterv != "" ? st_data(., clusterv, touse) : J(0, 1, .)
    all.G = clusters
    where = strtoreal(tokens(positions))
    at = selectindex(labelled)
    rest = selectindex(!labelled)

    b = V = .
    if (rows(at) < cols(all.X) + 2) {
        errprintf("too few hand-coded documents for this many coefficients\n")
        exit(2001)
    }
    L.X = all.X[at, .]
    L.y = all.y[at]
    L.yhat = all.yhat[at]
    L.id = clusters ? all.id[at] : J(0, 1, .)
    L.G = clusters

    _tx_glm(all.X, all.yhat, J(n, 1, 1), model, all.id, b, V)
    _tx_post(bmn, Vmn, b, V, where, total, constant)
    _tx_glm(L.X, L.y, 1 :/ prob[at], model, L.id, b, V)
    _tx_post(bgn, Vgn, b, V, where, total, constant)

    if (method == "dsl") {
        // Egami and others (arXiv 2306.04746): a pseudo-outcome that is right on average whatever the machine does
        pseudo = all.yhat + labelled :/ prob :* (all.y - all.yhat)
        _tx_glm(all.X, pseudo, J(n, 1, 1), model, all.id, b, V)
    }
    else {
        if (rows(rest) < cols(all.X) + 2) {
            errprintf("too few documents without hand codes: there is nothing to add to the hand-coded ones\n")
            exit(2001)
        }
        U.X = all.X[rest, .]
        U.yhat = all.yhat[rest]
        U.id = clusters ? all.id[rest] : J(0, 1, .)
        U.G = clusters
        lam = st_matrix(lamn)[1, 1]
        _tx_ppi(L, U, model, lam, b, V)
        st_matrix(lamn, lam)
    }
    _tx_post(bn, Vn, b, V, where, total, constant)
}
end
