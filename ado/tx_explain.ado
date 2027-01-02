*! version 0.9.0
* Which words drove a language model's classification: each word is taken out and the text classified again.
*   tx explain [textvar] [if] [in], model(name|file) [method(occlusion|lime|shapley) class(name) categories(list)
*       template(text) multiple samples(#) seed(#) top(#) maxlength(#) cpu frame(name) replace]
program define tx_explain, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] [if] [in], MODel(string) [METHod(string) CLass(string asis) ///
        CATegories(string asis) TEMPlate(string) MULTiple SAMPles(integer 0) SEED(integer -9) TOP(integer 10) ///
        MAXLength(integer 0) CPU FRAME(name) REPLACE]
    if "`method'" == "" local method occlusion
    if !inlist("`method'", "occlusion", "lime", "shapley") {
        display as error "method() is occlusion, lime or shapley"
        exit 198
    }
    if "`method'" == "occlusion" & `samples' != 0 {
        display as error "samples() goes with method(lime) and method(shapley)"
        exit 198
    }
    if "`method'" == "occlusion" & `seed' != -9 {
        display as error "seed() goes with method(lime) and method(shapley)"
        exit 198
    }
    if `seed' == -9 local seed 1
    if `samples' == 0 & "`method'" != "occlusion" local samples = cond("`method'" == "lime", 1000, 25)
    if `samples' < 0 | ("`method'" == "lime" & `samples' < 10) {
        display as error "samples() must be positive, and at least 10 with method(lime)"
        exit 198
    }
    if `seed' < 0 | `top' < 1 {
        display as error "seed() must not be negative and top() at least 1"
        exit 198
    }
    _tx_frame `frame', `replace'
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
    local id : char _dta[tx_id]
    if "`id'" != "" {
        capture confirm variable `id', exact
        if _rc local id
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
    local hypotheses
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
        local k 0
        foreach c of local categories {
            local ++k
            local shown`k' : copy local c
            local h : subinstr local template "{}" `"`c'"', all
            local hypotheses `"`hypotheses' "`h'""'
        }
        if `k' < 2 & "`multiple'" == "" {
            display as error "categories() needs at least two, or the option multiple"
            exit 198
        }
    }
    else {
        forvalues i = 1/`k' {
            local shown`i' : word `i' of `labels'
        }
    }
    * class(): a class of the model or one of the categories, by name or by number
    local chosen 0
    if `"`class'"' != "" {
        local wanted `class'
        forvalues i = 1/`k' {
            if `"`shown`i''"' == `"`wanted'"' local chosen `i'
        }
        if !`chosen' {
            local number = real(`"`wanted'"')
            if inrange(`number', 1, `k') & `number' == int(`number') local chosen `number'
        }
        if !`chosen' {
            display as error `"class(): `wanted' is not a class; the classes are"'
            forvalues i = 1/`k' {
                display as error `"    `i'  `shown`i''"'
            }
            exit 198
        }
    }

    marksample touse, novarlist
    quietly count if `touse'
    if !r(N) error 2000
    local gpu = "`cpu'" == ""
    local several = "`multiple'" != ""
    tempfile out
    global TX_ARG `"`out'"'
    capture noisily _tx_nn `text' if `touse', request(explain) args(`"`path'"' `gpu' `c(processors)' `maxlength' ///
        `method' `samples' `seed' `chosen' `several' `hypotheses')
    local rc = _rc
    macro drop TX_ARG
    if `rc' exit `rc'
    local n = real("`r(N)'")
    local words = real("`r(N_words)'")
    local cut = real("`r(N_truncated)'")
    local empty = real("`r(N_empty)'")
    local runs = real("`r(N_evaluations)'")
    if !`n' {
        display as error "none of the documents holds a word"
        exit 2000
    }

    * the words, in a frame of their own
    tempname result
    frame create `result'
    frame `result' {
        quietly import delimited using `"`out'"', delimiters("\t") varnames(1) case(preserve) bindquote(nobind) ///
            stringcols(3) numericcols(1 2 4 5 6 7 8) encoding("utf-8") clear
        quietly generate str1 category = ""
        forvalues i = 1/`k' {
            quietly replace category = `"`shown`i''"' if class == `i'
        }
        drop class
        rename category class
        order obs position word weight class p baseline r2
        if "`method'" != "shapley" drop baseline
        if "`method'" != "lime" drop r2
        format weight p %8.4f
    }
    * the identifier of each document, taken from the data
    if "`id'" != "" & !inlist("`id'", "obs", "position", "word", "weight", "class", "p", "baseline", "r2") {
        local here = c(frame)
        tempvar obs link
        quietly generate long `obs' = _n
        frame `result' {
            quietly frlink m:1 obs, frame(`here' `obs') generate(`link')
            quietly frget `id', from(`link')
            drop `link'
            order `id'
        }
    }

    display as text "model " as result "`label'" as text ", " ///
        as result cond("`method'" == "occlusion", "occlusion (each word left out in turn)", ///
        cond("`method'" == "lime", "LIME (a linear model of `samples' changed texts)", "Shapley values from `samples' orders of the words"))
    display as text "documents: " as result `n' as text "   words: " as result `words' ///
        as text "   texts the model read: " as result %12.0fc `runs'
    if `cut' {
        display as error "warning: `cut' documents were longer than the model reads; only the words it read are explained"
    }
    if `empty' display as error "warning: `empty' documents hold no word and are left out"
    frame `result' {
        preserve
        quietly generate double size = -abs(weight)
        quietly bysort obs (size position): generate long rank = _n
        quietly bysort obs: generate byte first = _n == 1
        quietly generate long document = sum(first)
        quietly keep if rank <= `top' & document <= 5
        local key obs
        if "`id'" != "" {
            capture confirm variable `id'
            if !_rc local key `id'
        }
        list `key' word weight class p, noobs sepby(obs) abbreviate(16)
        restore
    }
    display as text "weight: how much the word raised (+) or lowered (-) the probability of the class"
    if `n' > 5 display as text "the first 5 documents are shown; frame() keeps every word of every document"
    if "`frame'" != "" {
        frame `result': label variable weight "contribution to the probability of the class (`method')"
        frame `result': label variable p "probability of the class with every word"
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    return scalar N = `n'
    return scalar N_words = `words'
    return scalar N_truncated = `cut'
    return scalar N_evaluations = `runs'
    return local method `method'
end
