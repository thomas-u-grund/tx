* args: plugin, work folder holding data.csv (from reference.py), replications
args plugin work reps
clear all
set more off
program tx_ppi, plugin using("`plugin'")

* runs one method and leaves the named matrices b and V
capture program drop fit_one
program define fit_one
    args method
    matrix b = J(1, 3, .)
    matrix V = J(3, 3, .)
    plugin call tx_ppi y yhat x1 x2, `method' b V
    c_local lambda `lambda'
end

* 1. agreement with ppi_py
import delimited using "`work'/data.csv", asdouble clear
tempname fh
file open `fh' using "`work'/stata.csv", write replace
foreach m in classical naive ppi ppipp design {
    fit_one `m'
    forvalues j = 1/3 {
        file write `fh' "`m',`j'," %21.16e (b[1,`j']) "," %21.16e (sqrt(V[`j',`j'])) _n
    }
    if "`m'" == "ppipp" display "RESULT lambda `lambda'"
}
file close `fh'

* the design estimator is a regression on a pseudo-outcome: check it against regress
quietly count if !missing(y)
local pi = r(N) / _N
gen double pseudo = yhat + cond(missing(y), 0, (y - yhat) / `pi')
quietly regress pseudo x1 x2, vce(robust)
matrix R = e(V) * (e(df_r) / e(N))
matrix rb = e(b)
fit_one design
display "RESULT design_vs_regress b " %9.2e mreldif(b, rb) " V " %9.2e mreldif(V, R)

* 2. coverage of 95% intervals: 5,000 documents, 300 hand-coded, machine labels biased with respect to x1
set seed 20261226
foreach kind in continuous binary {
    foreach m in classical naive ppi ppipp design {
        local cover_`m' = 0
        local width_`m' = 0
        local mean_`m' = 0
    }
    * truth: the coefficient on x1 in the regression on the true labels
    if "`kind'" == "continuous" local truth = 1
    else local truth = .2
    forvalues r = 1/`reps' {
        quietly {
            clear
            set obs 5000
            gen double x1 = rnormal()
            gen double x2 = rbinomial(1, .4)
            if "`kind'" == "continuous" {
                gen double truey = .5 + x1 - .5 * x2 + rnormal()
                gen double yhat = .8 * truey + .3 * x1 + .5 * rnormal()
            }
            else {
                * linear probability model, so the true slope on x1 is exactly 0.2
                gen double p = .5 + .2 * max(-2, min(2, x1)) - .05 * x2
                gen double truey = runiform() < p
                gen double yhat = cond(runiform() < .1 + .25 * (x1 > 0), 1 - truey, truey)
                * with x1 clipped at +-2 the slope on unclipped x1 is 0.2 * P(|x1| < 2)
                local truth = .2 * (normal(2) - normal(-2))
            }
            gen double y = truey if runiform() < 300 / 5000
            foreach m in classical naive ppi ppipp design {
                fit_one `m'
                local est = b[1,1]
                local se = sqrt(V[1,1])
                local cover_`m' = `cover_`m'' + (abs(`est' - `truth') <= invnormal(.975) * `se')
                local width_`m' = `width_`m'' + 2 * invnormal(.975) * `se'
                local mean_`m' = `mean_`m'' + `est'
            }
        }
    }
    foreach m in classical naive ppi ppipp design {
        display "RESULT sim `kind' `m' truth " %5.3f `truth' " mean " %5.3f `mean_`m''/`reps' " coverage " %5.3f `cover_`m''/`reps' " width " %5.3f `width_`m''/`reps'
    }
}
exit, clear STATA
