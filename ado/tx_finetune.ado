*! version 0.9.0
* Fine-tunes a BERT-type language model on hand codes, and saves it as a model tx classify can use.
*   tx finetune classvar [if] [in], model(name|file) saving(filename) [text(varname) epochs(#) batch(#) lrate(#)
*       headrate(#) layers(#) validation(#) cluster(varname) balance seed(#) maxlength(#) generate(newvar)
*       frame(name) replace]
program define tx_finetune, rclass
    version 17.0
    syntax varname [if] [in], MODel(string) SAVing(string) [TEXT(varname string) EPOCHs(integer 4) BATCH(integer 16) ///
        LRate(real 5e-5) HEADRate(real 1e-3) LAYers(numlist integer max=1 >=0) VALidation(real .2) CLUSTER(varname) ///
        BALance SEED(integer 1) MAXLength(integer 0) GENerate(name) FRAME(name) REPLACE]
    if `epochs' < 1 | `batch' < 1 {
        display as error "epochs() and batch() must be at least 1"
        exit 198
    }
    if !(`lrate' > 0) | !(`headrate' > 0) {
        display as error "lrate() and headrate() must be positive"
        exit 198
    }
    if !(`validation' >= 0 & `validation' < 1) {
        display as error "validation() is a share from 0 up to, not including, 1"
        exit 198
    }
    if `seed' < 0 | `maxlength' < 0 {
        display as error "seed() and maxlength() must not be negative"
        exit 198
    }
    if "`cluster'" != "" & `validation' == 0 {
        display as error "cluster() holds whole groups out: it needs validation() above 0"
        exit 198
    }
    * all of them: the plugin takes no more than the model has
    if "`layers'" == "" local layers 9999
    local classvar `varlist'
    if "`text'" == "" local text : char _dta[tx_text]
    if "`text'" == "" {
        display as error "name the text variable with text(), or declare one with tx set"
        exit 459
    }
    capture confirm string variable `text', exact
    if _rc {
        display as error "`text' is not a string variable in the data"
        exit 109
    }
    if "`text'" == "`classvar'" {
        display as error "the class variable cannot be the text"
        exit 198
    }
    if "`generate'" != "" {
        if "`replace'" == "" confirm new variable `generate'
        if inlist("`generate'", "`text'", "`classvar'", "`cluster'") {
            display as error "generate() would overwrite the text, class or cluster variable"
            exit 198
        }
    }
    _tx_frame `frame', `replace'
    _tx_model, model(`"`model'"')
    local base `"`r(path)'"'
    local basename `r(name)'
    if !regexm(lower(`"`saving'"'), "\.gguf$") local saving `"`saving'.gguf"'
    if "`replace'" == "" confirm new file `"`saving'"'
    mata: st_local("same", strofreal(pathresolve(pwd(), st_local("saving")) == pathresolve(pwd(), st_local("base"))))
    if `same' {
        display as error "saving() cannot be the model you start from"
        exit 198
    }

    marksample touse, strok
    if "`cluster'" != "" markout `touse' `cluster', strok
    quietly count if `touse'
    if r(N) < 10 {
        display as error "fine-tuning needs at least 10 coded documents"
        exit 2001
    }
    tempvar y group sample
    quietly egen long `y' = group(`classvar') if `touse'
    summarize `y', meanonly
    local k = r(max)
    if `k' < 2 | `k' > 200 {
        display as error "`classvar' must take between 2 and 200 values; it takes `k'"
        exit 198
    }
    * the names of the classes: the value labels, or the values themselves
    local labels
    local lbl : value label `classvar'
    local numeric = substr("`: type `classvar''", 1, 3) != "str"
    forvalues i = 1/`k' {
        quietly levelsof `classvar' if `y' == `i', local(value) clean
        local name `"`value'"'
        if "`lbl'" != "" local name : label `lbl' `value'
        local name : subinstr local name `"""' "'", all
        local labels `"`labels' "`name'""'
    }
    if "`cluster'" != "" quietly egen long `group' = group(`cluster') if `touse'
    else quietly generate byte `group' = .
    quietly generate byte `sample' = .

    display as text "fine-tuning " as result "`basename'" as text " on the codes in " as result "`classvar'" ///
        as text " (`k' classes), on the processor; this can take a while"
    tempfile history
    global TX_ARG `"`history'"'
    capture noisily _tx_nn `text' `y' `group' `sample' if `touse', request(finetune) args(`"`base'"' `"`saving'"' ///
        `c(processors)' `maxlength' `epochs' `batch' `lrate' `headrate' `layers' `validation' ///
        `= "`balance'" != ""' `seed' `labels')
    local rc = _rc
    macro drop TX_ARG
    if `rc' exit `rc'
    local n = real("`r(N)'")
    local train = real("`r(N_train)'")
    local valid = real("`r(N_valid)'")
    local cut = real("`r(N_truncated)'")
    local best = real("`r(best_epoch)'")
    local loss `r(loss)'
    local accuracy `r(accuracy)'
    local f1 `r(f1)'

    * tx ppi and tx dsl must be able to tell that codes from this model saw these hand codes
    quietly checksum `"`saving'"'
    local stamp `r(checksum)'_`r(filelen)'
    foreach v of varlist _all {
        foreach c in tx_trained tx_ftsample {
            local models : char `v'[`c']
            local others : list models - stamp
            if "`others'" != "`models'" char `v'[`c'] `others'
        }
    }
    local models : char `classvar'[tx_trained]
    char `classvar'[tx_trained] `models' `stamp'
    if "`generate'" != "" {
        _tx_dropvar `generate'
        rename `sample' `generate'
        label define `generate' 1 "learnt from" 2 "held out", replace
        label values `generate' `generate'
        label variable `generate' "part in fine-tuning `classvar'"
        char `generate'[tx_ftsample] `stamp'
    }
    if "`frame'" != "" {
        tempname result
        frame create `result'
        frame `result' {
            quietly import delimited using `"`history'"', delimiters("\t") varnames(1) case(preserve) ///
                numericcols(1 2 3 4 5) clear
            label variable train_loss "loss on the documents learnt from"
            label variable valid_loss "loss on the documents held out"
            label variable accuracy "share of held-out documents right"
            label variable f1 "macro F1 on the held-out documents"
        }
        capture frame drop `frame'
        frame rename `result' `frame'
    }

    display
    display as text "documents learnt from: " as result `train' as text "   held out: " as result `valid'
    if `cut' display as error "warning: `cut' documents were longer than `= cond(`maxlength', "maxlength()", "the model reads")' and were cut"
    if `valid' {
        display as text "kept: epoch " as result `best' as text " (lowest loss on the held-out documents); share right " ///
            as result %5.3f `accuracy' as text ", macro F1 " as result %5.3f `f1'
        display as text "(the held-out documents chose the epoch: check the model on others before you trust the figure)"
    }
    else display as text "no documents held out: nothing says how good the model is"
    display as text "saved: " as result `"`saving'"'
    display as text `"use it with: tx classify `text', model("`saving'") generate(ft_)"'
    return scalar N = `n'
    return scalar N_train = `train'
    return scalar N_valid = `valid'
    return scalar N_truncated = `cut'
    return scalar N_classes = `k'
    return scalar best_epoch = `best'
    if `valid' {
        return scalar loss = `loss'
        return scalar accuracy = `accuracy'
        return scalar f1 = `f1'
    }
    return local file `"`saving'"'
end
