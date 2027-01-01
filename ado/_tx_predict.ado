*! version 0.9.0
* predict after tx ppi and tx dsl
program define _tx_predict
    version 17.0
    syntax newvarname [if] [in] [, XB PR]
    marksample touse, novarlist
    if "`xb'" != "" & "`pr'" != "" {
        display as error "give one of xb and pr"
        exit 198
    }
    if "`pr'" != "" & "`e(model)'" != "logit" {
        display as error "pr is for logistic models"
        exit 198
    }
    tempvar index
    tempname b
    matrix `b' = e(b)
    quietly matrix score double `index' = `b' if `touse'
    if "`e(model)'" == "logit" & "`xb'" == "" {
        generate `typlist' `varlist' = invlogit(`index') if `touse'
        label variable `varlist' "Probability"
    }
    else {
        generate `typlist' `varlist' = `index' if `touse'
        label variable `varlist' "Linear prediction"
    }
end
