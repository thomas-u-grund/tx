*! version 0.9.0
* Class probabilities from a fine-tuned classifier, or for categories you name (zero-shot).
*   tx classify [textvar] [if] [in], model(name|file) generate(prefix) [categories(list) template(text) multiple maxlength(#) truncation(error|warn|allow) cpu replace]
program define tx_classify, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] [if] [in], MODel(string) GENerate(name) [CATegories(string asis) TEMPlate(string) MULTiple MAXLength(integer 0) TRUNCation(string) CPU REPLACE]
    if "`truncation'" == "" local truncation warn
    if !inlist("`truncation'", "error", "warn", "allow") {
        display as error "truncation() takes error, warn or allow"
        exit 198
    }
    _tx_model, model(`"`model'"')
    local path `"`r(path)'"'
    local label `r(name)'
    local text `varlist'
    if "`text'" == "" local text : char _dta[tx_text]
    if "`text'" == "" {
        display as error "name the text variable, or declare one with tx set"
        exit 459
    }
    capture confirm string variable `text', exact
    if _rc {
        display as error "`text' is not a string variable in the data"
        exit 109
    }

    _tx_nn, request(info) args(`"`path'"')
    local k = real("`r(n_cls)'")
    local labels `r(labels)'
    if `k' < 2 {
        display as error "model `label' is not a classifier; see {help tx embed}"
        exit 498
    }
    local zero = `"`categories'"' != ""
    local nli : list posof "entailment" in labels
    if !`zero' & (`"`template'"' != "" | "`multiple'" != "") {
        display as error "template() and multiple go with categories()"
        exit 198
    }
    if !`zero' & `nli' {
        display as error "model `label' judges whether one text follows from another: name your categories()"
        exit 198
    }
    if `zero' {
        if !`nli' {
            display as error "model `label' has classes of its own (`labels') and cannot take categories()"
            exit 198
        }
        if `"`template'"' == "" local template "This text is about {}."
        if !strpos(`"`template'"', "{}") {
            display as error "template() needs {}, where each category goes"
            exit 198
        }
        local labels
        local hypotheses
        local k 0
        foreach c of local categories {
            local ++k
            local text`k' : copy local c
            local h : subinstr local template "{}" `"`c'"', all
            local hypotheses `"`hypotheses' "`h'""'
            * a variable name made from the category, or c1, c2, ... when that gives none
            local short = substr(ustrregexra(ustrlower(`"`c'"'), "[^a-z0-9]+", "_"), 1, 20)
            local short = ustrregexra("`short'", "^_+|_+$", "")
            local taken : list posof "`short'" in labels
            if "`short'" == "" | "`short'" == "class" | `taken' local short c`k'
            local labels `labels' `short'
        }
        if `k' < 2 & "`multiple'" == "" {
            display as error "categories() needs at least two, or the option multiple"
            exit 198
        }
    }
    local news
    foreach c in `labels' class {
        local v `generate'`c'
        confirm name `v'
        if "`replace'" == "" confirm new variable `v'
        if "`v'" == "`text'" {
            display as error "generate() would overwrite the text variable"
            exit 198
        }
        local news `news' `v'
    }
    marksample touse, novarlist
    local temps
    local i 0
    foreach v of local news {
        local ++i
        tempvar t`i'
        quietly generate double `t`i'' = .
        local temps `temps' `t`i''
    }
    local gpu = "`cpu'" == ""
    if `zero' {
        local several = "`multiple'" != ""
        _tx_nn `text' `temps' if `touse', request(zeroshot) args(`"`path'"' `gpu' `c(processors)' `maxlength' `several' `hypotheses')
    }
    else {
        _tx_nn `text' `temps' if `touse', request(classify) args(`"`path'"' `gpu' `c(processors)' `maxlength')
    }
    local n = real("`r(N)'")
    local cut = real("`r(N_truncated)'")
    local tokens = real("`r(N_tokens)'")
    if `cut' > 0 & "`truncation'" == "error" {
        display as error "`cut' of `n' documents are longer than the model reads; no variables were made (truncation(error))"
        display as error "Split or shorten them, or use truncation(warn) or truncation(allow) to judge them by their beginning"
        exit 498
    }

    local i 0
    foreach v of local news {
        local ++i
        _tx_dropvar `v'
        rename `t`i'' `v'
    }
    local i 0
    foreach c of local labels {
        local ++i
        local shown : copy local c
        if `zero' local shown : copy local text`i'
        label variable `generate'`c' `"probability of `shown' (`label')"'
        local define `"`define' `i' "`shown'""'
    }
    capture label drop `generate'class
    label define `generate'class `define'
    label values `generate'class `generate'class
    quietly compress `generate'class
    label variable `generate'class "most probable class (`label')"
    * which model made the codes, so that tx ppi and tx dsl can tell if it learnt from the hand codes
    quietly checksum `"`path'"'
    local stamp `r(checksum)'_`r(filelen)'
    foreach v of local news {
        char `v'[tx_model] `stamp'
    }

    display as text "documents: " as result `n' as text " (from `text')"
    if `cut' > 0 & "`truncation'" == "warn" {
        display as error "warning: `cut' of `n' documents were longer than the model reads and were cut:"
        display as error "only their beginning was used"
    }
    tabulate `generate'class if `touse'
    return scalar N = `n'
    return scalar N_truncated = `cut'
    return scalar N_tokens = `tokens'
    return local labels `labels'
    return local variables `news'
end
