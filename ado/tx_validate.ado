*! version 0.9.0
* How well do machine codes agree with hand codes?
*   tx validate machinevar humanvar [if] [in] [, probability(varname) continuous]
program define tx_validate, rclass
    version 17.0
    syntax varlist(min=2 max=2) [if] [in] [, PRobability(varname numeric) CONTinuous]
    gettoken machine human : varlist
    local human = trim("`human'")
    marksample touse, strok
    tempvar w
    * without probability(), documents drawn by tx gold sample carry the probability it recorded
    if "`probability'" == "" {
        quietly count if `touse'
        if r(N) {
            foreach v of varlist _all {
                local p : char `v'[tx_prob]
                if "`p'" == "" continue
                capture confirm numeric variable `v' `p', exact
                if _rc continue
                quietly count if `touse' & (`v' != 1 | missing(`p'))
                if r(N) continue
                local probability `p'
                display as text "(probability(`p') assumed: all these documents were drawn by tx gold sample, `v')"
                continue, break
            }
        }
    }
    if "`probability'" == "" quietly generate byte `w' = 1 if `touse'
    else {
        markout `touse' `probability'
        capture assert `probability' > 0 & `probability' <= 1 if `touse'
        if _rc {
            display as error "probability() must lie in (0, 1]"
            exit 459
        }
        quietly generate double `w' = 1 / `probability' if `touse'
    }
    quietly count if `touse'
    local n = r(N)
    if `n' < 2 {
        display as error "fewer than 2 documents have both codes"
        exit 2001
    }

    if "`continuous'" != "" {
        confirm numeric variable `machine' `human'
        mata: _tx_continuous("`machine'", "`human'", "`w'", "`touse'")
        display as text "documents with both codes: " as result `n'
        display as text "  correlation           " as result %9.4f r(corr)
        display as text "  mean absolute error   " as result %9.4f r(mae)
        display as text "  root mean sq. error   " as result %9.4f r(rmse)
        display as text "  bias (machine - hand) " as result %9.4f r(bias)
        display as text "  Krippendorff's alpha  " as result %9.4f r(alpha)
        foreach s in corr mae rmse bias alpha {
            return scalar `s' = r(`s')
        }
        return scalar N = `n'
        exit
    }

    * two numeric variables, only one with value labels: the labels are read for both
    tempvar coded
    capture confirm numeric variable `machine' `human'
    if !_rc {
        local lm : value label `machine'
        local lh : value label `human'
        if ("`lm'" == "") != ("`lh'" == "") {
            local from = cond("`lm'" == "", "machine", "human")
            quietly generate double `coded' = ``from''
            label values `coded' `lm'`lh'
            local `from' `coded'
        }
    }
    tempvar m h
    _tx_labels `machine', generate(`m')
    _tx_labels `human', generate(`h')
    mata: _tx_categorical("`m'", "`h'", "`w'", "`touse'")
    tempname per confusion
    matrix `per' = r(table)
    matrix `confusion' = r(confusion)
    local agree = r(agreement)
    local kappa = r(kappa)
    local alpha = r(alpha)
    local f1 = r(macro_f1)

    display as text "documents with both codes: " as result `n'
    if "`probability'" != "" display as text "(weighted by the inverse of " as result "`probability'" as text ")"
    display as text "  agreement             " as result %9.4f `agree'
    display as text "  Cohen's kappa         " as result %9.4f `kappa'
    display as text "  Krippendorff's alpha  " as result %9.4f `alpha' as text cond("`probability'" != "", "  (unweighted)", "")
    display as text "  macro F1              " as result %9.4f `f1'
    matlist `per', title("By category") format(%9.4g)
    matlist `confusion', title("Hand code (rows) by machine code (columns)") format(%9.4g)

    return matrix table = `per'
    return matrix confusion = `confusion'
    return scalar N = `n'
    return scalar agreement = `agree'
    return scalar kappa = `kappa'
    return scalar alpha = `alpha'
    return scalar macro_f1 = `f1'
end

version 17.0
mata:
void _tx_continuous(string scalar mv, string scalar hv, string scalar wv, string scalar touse)
{
    real colvector m, h, w, both
    real scalar mm, mh, observed, expected

    m = st_data(., mv, touse)
    h = st_data(., hv, touse)
    w = st_data(., wv, touse)
    mm = sum(w :* m) / sum(w)
    mh = sum(w :* h) / sum(w)
    st_rclear()
    st_numscalar("r(corr)", sum(w :* (m :- mm) :* (h :- mh)) / sqrt(sum(w :* (m :- mm) :^ 2) * sum(w :* (h :- mh) :^ 2)))
    st_numscalar("r(mae)", sum(w :* abs(m - h)) / sum(w))
    st_numscalar("r(rmse)", sqrt(sum(w :* (m - h) :^ 2) / sum(w)))
    st_numscalar("r(bias)", sum(w :* (m - h)) / sum(w))
    // interval data, two coders: disagreement within documents against disagreement between any two values
    both = m \ h
    observed = mean((m - h) :^ 2)
    expected = 2 * variance(both)
    st_numscalar("r(alpha)", 1 - observed / expected)
}

void _tx_categorical(string scalar mv, string scalar hv, string scalar wv, string scalar touse)
{
    string colvector m, h, levels
    real colvector w, im, ih, pooled
    real matrix C, per
    real scalar i, k, n, total, po, pe, tp, predicted, actual, p, r, expected

    m = st_sdata(., mv, touse)
    h = st_sdata(., hv, touse)
    w = st_data(., wv, touse)
    n = rows(m)
    w = w * n / sum(w)    // counts add up to the number of documents, weighted or not
    levels = uniqrows(m \ h)
    // numeric codes are listed in numeric order
    if (!hasmissing(strtoreal(levels))) levels = levels[order(strtoreal(levels), 1)]
    k = rows(levels)
    if (k > 100) {
        errprintf("more than 100 categories; for measurements use the continuous option\n")
        exit(198)
    }
    im = ih = J(n, 1, 0)
    for (i = 1; i <= k; i++) {
        im = im + i * (m :== levels[i])
        ih = ih + i * (h :== levels[i])
    }
    C = J(k, k, 0)
    for (i = 1; i <= n; i++) C[ih[i], im[i]] = C[ih[i], im[i]] + w[i]
    total = sum(C)
    po = trace(C) / total
    pe = sum(rowsum(C) :* colsum(C)') / total^2
    per = J(k, 4, .)
    for (i = 1; i <= k; i++) {
        tp = C[i, i]
        predicted = sum(C[., i])
        actual = sum(C[i, .])
        p = predicted > 0 ? tp / predicted : 0
        r = actual > 0 ? tp / actual : 0
        per[i, .] = (p, r, (p + r > 0 ? 2 * p * r / (p + r) : 0), actual)
    }
    // Krippendorff's alpha, nominal, two coders, every document coded by both
    pooled = J(k, 1, 0)
    for (i = 1; i <= n; i++) {
        pooled[im[i]] = pooled[im[i]] + 1
        pooled[ih[i]] = pooled[ih[i]] + 1
    }
    expected = ((2 * n)^2 - sum(pooled :^ 2)) / (2 * n * (2 * n - 1))

    st_rclear()
    st_numscalar("r(agreement)", po)
    st_numscalar("r(kappa)", pe < 1 ? (po - pe) / (1 - pe) : .)
    st_numscalar("r(alpha)", expected > 0 ? 1 - mean(im :!= ih) / expected : .)
    st_numscalar("r(macro_f1)", mean(per[., 3]))
    st_matrix("r(table)", per)
    st_matrix("r(confusion)", C)
    for (i = 1; i <= k; i++) {
        levels[i] = usubstr(subinstr(subinstr(subinstr(levels[i], ".", "_"), ":", "_"), char(34), "_"), 1, 32)
    }
    st_matrixrowstripe("r(table)", (J(k, 1, ""), levels))
    st_matrixcolstripe("r(table)", (J(4, 1, ""), ("precision" \ "recall" \ "F1" \ "n")))
    st_matrixrowstripe("r(confusion)", (J(k, 1, ""), levels))
    st_matrixcolstripe("r(confusion)", (J(k, 1, ""), levels))
}
end
