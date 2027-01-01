*! version 0.9.0
* Predicts the class of documents with a model of tx train.
program define tx_predict, rclass
    version 17.0
    // tx predict newvar, or generate(newvar) as in the other commands of tx
    syntax [anything(name=positional id="new variable")] [if] [in], MODel(name) DTM(name) [GENerate(name) PRobability(name) REPLACE]
    if (`"`positional'"' != "") + ("`generate'" != "") != 1 {
        display as error "name the new variable, either after tx predict or in generate()"
        exit 198
    }
    local new `positional' `generate'
    confirm name `new'
    if `: word count `new'' != 1 {
        display as error "one new variable only"
        exit 198
    }
    if "`replace'" == "" confirm new variable `new'
    _tx_object `model', kind(clf)
    local fit `"`r(path)'"'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    if inlist("`new'", "`text'", "`id'", "`: char _dta[tx_id]'") {
        display as error "`new' is the text or identifier variable"
        exit 198
    }
    _tx_core, request(describe) args(`"`path'"')
    local options `"`r(options)'"'
    _tx_core, request(classes) args(`"`fit'"')
    local method `r(method)'
    local numeric `r(numeric)'
    local k `r(N_classes)'
    local width `r(width)'
    local values `"`r(values)'"'
    local labels `"`r(labels)'"'
    if `"`options'"' != `"`r(options)'"' {
        display as text "note: `dtm' was made with other options than the matrix the model learnt from"
    }
    marksample touse, novarlist
    tempvar guess
    if `numeric' quietly generate double `guess' = .
    else quietly generate str`width' `guess' = ""
    local scores
    if "`probability'" != "" {
        forvalues a = 1/`k' {
            confirm name `probability'`a'
            if "`replace'" == "" confirm new variable `probability'`a'
            if inlist("`probability'`a'", "`new'", "`text'", "`id'", "`: char _dta[tx_id]'") {
                display as error "probability() would overwrite `probability'`a'"
                exit 198
            }
            tempvar p`a'
            quietly generate double `p`a'' = .
            local scores `scores' `p`a''
        }
    }
    _tx_core `text' `id' `guess' `scores' if `touse', request(predict) args(`"`fit'"' `"`path'"')
    local n `r(N)'
    local known `r(known)'
    _tx_dropvar `new'
    rename `guess' `new'
    quietly checksum `"`fit'"'
    local stamp `r(checksum)'_`r(filelen)'
    char `new'[tx_model] `stamp'
    label variable `new' "predicted by `model' (from `text')"

    * the value labels the model learnt
    local rest `"`labels'"'
    local value `"`values'"'
    local define
    forvalues a = 1/`k' {
        local v
        local t
        gettoken v value : value, parse("`=char(30)'")
        if `"`v'"' != char(30) gettoken skip value : value, parse("`=char(30)'")
        gettoken t rest : rest, parse("`=char(30)'")
        if `"`t'"' == char(30) local t
        else gettoken skip rest : rest, parse("`=char(30)'")
        local class`a' = cond(`"`t'"' != "", `"`t'"', `"`v'"')
        if `numeric' & `"`t'"' != "" {
            local define `"`define' `v' `"`t'"'"'
        }
    }
    if `"`define'"' != "" {
        label define `new'_tx `define', replace
        label values `new' `new'_tx
    }
    if "`probability'" != "" {
        local kind = cond(inlist("`method'", "svm", "seeded"), "score", "probability")
        forvalues a = 1/`k' {
            _tx_dropvar `probability'`a'
            rename `p`a'' `probability'`a'
            char `probability'`a'[tx_model] `stamp'
            label variable `probability'`a' `"`kind' of `class`a''"'
        }
    }
    display as text "predicted " as result `n' as text " documents; the model knows " ///
        as result %4.1f 100 * `known' as text "% of their words"
    return scalar N = `n'
    return scalar known = `known'
end
