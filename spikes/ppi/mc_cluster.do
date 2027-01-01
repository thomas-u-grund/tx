* Monte Carlo: coverage of 95% intervals of tx ppi and tx dsl with and without cluster()
* stata-mp -b do mc_cluster.do <repo> <outdir> <clusters> <icc> <design: equal|unequal|whole|strata> <replications> <seed>
* The runs of 28 December 2026 (mc_cluster_results.csv): 2000 replications, icc .3 or 0.
args repo outdir G icc design reps seed
clear all
set more off
set varabbrev off
adopath ++ "`repo'/ado"
local N 4000
local n 400
scalar tau = sqrt(`icc' / (1 - `icc'))

* one data set: G clusters; x, the outcome and the error of the machine vary between clusters
program define dgp
    args G N design big
    drop _all
    quietly set obs `N'
    gen long id = _n
    if "`design'" == "unequal" {
        * very unequal speakers: cluster k of G holds the share sqrt(k/G) - sqrt((k-1)/G) of the documents
        gen long g = 1 + floor(`G' * runiform()^2)
    }
    else gen long g = ceil(_n * `G' / _N)
    foreach v in xg u v w {
        bysort g (id): gen double `v' = rnormal() if _n == 1
        by g: replace `v' = `v'[1]
    }
    sort id
    gen byte high = 0
    gen double x = sqrt(.5) * xg + sqrt(.5) * rnormal()
    quietly replace high = x > 0
    * linear outcome, machine code wrong in a way that depends on x and on the cluster
    gen double y = 1 + .5 * x + scalar(tau) * u + rnormal()
    gen double m = .8 * y + .2 * x + .5 * scalar(tau) * v + .6 * rnormal()
    * binary outcome, the same with misclassification
    gen byte z = -.3 + .8 * x + 1.8 * scalar(tau) * w + logit(runiform()) > 0
    gen byte mz = cond(runiform() < invlogit(-1.8 + .7 * x + 1.2 * scalar(tau) * v), 1 - z, z)
end

set seed 12345
* the coefficients of the population (the logit coefficients are not .8 once the cluster effect is averaged out)
dgp 200000 2000000 equal
quietly logit z x
scalar lb1 = _b[x]
scalar lb0 = _b[_cons]
display "truth logit " lb1 " " lb0

set seed `seed'
tempname post
postfile `post' int rep str6 method str8 model byte clustered str5 term double(b se df lambda) using "`outdir'/r_`design'_`G'_`icc'.dta", replace
forvalues r = 1/`reps' {
    quietly dgp `G' `N' `design'
    if "`design'" == "whole" {
        * every document of 10% of the clusters is coded
        quietly gen double a = runiform() if g != g[_n-1]
        quietly bysort g (id): replace a = a[1]
        sort a g id
        local take = round(.1 * `G')
        quietly egen int rank = group(a g)
        quietly gen byte s = rank <= `take'
        gen double p = `take' / `G'
    }
    else if "`design'" == "strata" {
        * unequal probabilities by x: tx dsl only
        quietly tx gold sample, n(200) generate(s) by(high)
        gen double p = s_p
    }
    else {
        quietly gen double a = runiform()
        sort a
        quietly gen byte s = _n <= `n'
        gen double p = `n' / _N
    }
    sort id
    quietly gen double h = y if s
    quietly gen byte hz = z if s
    foreach method in dsl ppi {
        foreach model in regress logit {
            local yv = cond("`model'" == "logit", "mz", "m")
            local gv = cond("`model'" == "logit", "hz", "h")
            foreach cl in 0 1 {
                local opt = cond(`cl', "cluster(g)", "")
                local prob = cond("`method'" == "dsl", "probability(p)", "")
                capture quietly tx `method' `model' `yv' x, gold(`gv') sample(s) `prob' `opt' nocompare
                if _rc continue
                local lam = cond("`method'" == "ppi", e(lambda), .)
                local df = e(df_r)
                post `post' (`r') ("`method'") ("`model'") (`cl') ("x") (_b[x]) (_se[x]) (`df') (`lam')
                post `post' (`r') ("`method'") ("`model'") (`cl') ("cons") (_b[_cons]) (_se[_cons]) (`df') (`lam')
                if "`method'" == "dsl" {
                    foreach what in gold machine {
                        matrix B = e(b_`what')
                        matrix V = e(V_`what')
                        post `post' (`r') ("`what'") ("`model'") (`cl') ("x") (B[1,1]) (sqrt(V[1,1])) (`df') (.)
                        post `post' (`r') ("`what'") ("`model'") (`cl') ("cons") (B[1,2]) (sqrt(V[2,2])) (`df') (.)
                    }
                }
            }
        }
    }
}
postclose `post'

use "`outdir'/r_`design'_`G'_`icc'.dta", clear
gen double truth = cond(model == "regress", cond(term == "x", .5, 1), cond(term == "x", scalar(lb1), scalar(lb0)))
gen double crit = cond(missing(df), invnormal(.975), invttail(df, .025))
gen byte cover = abs(b - truth) <= crit * se
gen double width = 2 * crit * se
collapse (mean) cover width b se lambda truth (sd) sdb = b (count) reps = b, by(method model clustered term)
gen G = `G'
gen icc = `icc'
gen str8 design = "`design'"
export delimited using "`outdir'/s_`design'_`G'_`icc'.csv", replace
exit, clear STATA
