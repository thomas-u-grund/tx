* tx ppi and tx dsl, with and without cluster(), on four simulated data sets; infer_check.R recomputes everything
args repo
clear all
set more off
adopath ++ "`repo'/ado"
adopath ++ "`repo'/plugins/macos"
tempname h
file open `h' using tx.csv, write replace
file write `h' "data,method,model,clustered,term,b,se,lambda,df" _n
local k 0
foreach spec in "20 doc" "100 doc" "40 whole" "4000 doc" {
    local ++k
    local G : word 1 of `spec'
    local design : word 2 of `spec'
    clear
    set seed `=1000 + `k''
    set obs 4000
    gen long id = _n
    gen long g = 1 + floor(`G' * runiform()^1.3)
    if `G' == 4000 replace g = _n
    foreach v in xg u v w {
        bysort g (id): gen double `v' = rnormal() if _n == 1
        by g: replace `v' = `v'[1]
    }
    sort id
    gen double x = sqrt(.5) * xg + sqrt(.5) * rnormal()
    gen double y = 1 + .5 * x + .65 * u + rnormal()
    gen double m = .8 * y + .2 * x + .33 * v + .6 * rnormal()
    gen byte z = -.3 + .8 * x + 1.2 * w + logit(runiform()) > 0
    gen byte mz = cond(runiform() < invlogit(-1.8 + .7 * x + .8 * v), 1 - z, z)
    if "`design'" == "whole" {
        gen double a = runiform() if g != g[_n-1]
        bysort g (id): replace a = a[1]
        egen int rank = group(a g)
        gen byte s = rank <= 6
    }
    else {
        gen double a = runiform()
        sort a
        gen byte s = _n <= 400
        sort id
    }
    gen double hh = y if s
    gen byte hz = z if s
    format x y m hh %24.17g
    export delimited id g x y m z mz s hh hz using data`k'.csv, replace datafmt
    foreach method in ppi dsl {
        foreach model in regress logit {
            local yv = cond("`model'" == "logit", "mz", "m")
            local gv = cond("`model'" == "logit", "hz", "hh")
            foreach cl in 0 1 {
                local opt = cond(`cl', "cluster(g)", "")
                quietly tx `method' `model' `yv' x, gold(`gv') sample(s) `opt' nocompare
                local lam = cond("`method'" == "ppi", e(lambda), .)
                local df = e(df_r)
                file write `h' "`k',`method',`model',`cl',x," %24.17g (_b[x]) "," %24.17g (_se[x]) "," %24.17g (`lam') ",`df'" _n
                file write `h' "`k',`method',`model',`cl',cons," %24.17g (_b[_cons]) "," %24.17g (_se[_cons]) "," %24.17g (`lam') ",`df'" _n
            }
        }
    }
}
file close `h'
exit, clear STATA
