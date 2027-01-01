*! version 0.9.0
* How topic proportions differ with covariates, after tx stm, name().
*   tx effect varlist [if] [in], model(name) [topics(numlist) draws(#) seed(#) level(#)]
program define tx_effect, eclass
    version 17.0
    local cmdline `"tx effect `0'"'
    syntax varlist(fv numeric) [if] [in], MODel(name) [TOPics(numlist integer >0) DRAWs(integer 25) SEED(integer 1) Level(cilevel)]
    if `draws' < 1 | `seed' < 0 {
        display as error "draws() must be positive and seed() not negative"
        exit 198
    }
    _tx_object `model', kind(stm)
    local object `"`r(path)'"'
    _tx_data
    local text `r(text)'
    local id `r(id)'
    marksample touse
    _rmcoll `varlist' if `touse', expand
    local terms `r(varlist)'
    fvrevar `terms' if `touse'
    local all `r(varlist)'
    local xvars
    local names
    local i 0
    foreach t of local terms {
        local ++i
        _ms_parse_parts `t'
        if !r(omit) {
            local v : word `i' of `all'
            local xvars `xvars' `v'
            local names `names' `t'
        }
    }
    local p : word count `xvars'
    if "`topics'" == "" {
        _tx_core, request(model) args(`"`object'"')
        numlist "1/`r(k)'"
        local topics `r(numlist)'
    }
    local q = (`p' + 1) * `: word count `topics''
    tempname b V
    matrix `b' = J(1, `q', 0)
    matrix `V' = J(`q', `q', 0)
    tempvar in
    quietly generate byte `in' = 0
    _tx_core `text' `id' `xvars' `in' if `touse', request(effect) args(`"`object'"' `p' `draws' `seed' `b' `V' `topics')
    local n = `r(N)'
    local columns
    foreach t of local topics {
        foreach x in `names' _cons {
            local columns `columns' topic`t':`x'
        }
    }
    matrix colnames `b' = `columns'
    matrix colnames `V' = `columns'
    matrix rownames `V' = `columns'
    quietly replace `touse' = `in'
    ereturn post `b' `V', obs(`n') dof(`=`n' - `p' - 1') esample(`touse')
    ereturn local cmdline `"`cmdline'"'
    ereturn local cmd "tx_effect"
    ereturn local model "`model'"
    ereturn scalar draws = `draws'
    display _n as text "Topic proportions by covariates" _col(52) "documents = " as result `n'
    ereturn display, level(`level')
end
