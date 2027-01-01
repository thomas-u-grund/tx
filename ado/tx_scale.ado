*! version 0.9.0
* Positions of documents on one dimension: Wordfish, Wordscores when reference() gives known scores, or latent
* semantic scaling when high() and low() give seed words.
program define tx_scale, rclass
    version 17.0
    syntax [if] [in], DTM(name) GENerate(name) [REFerence(varname numeric) SE(name) REScaled(name) AFFinity ///
        DIRection(numlist integer min=2 max=2 >0) SMOOTH(real 0) FRAME(name) MAXITer(integer 1000) ///
        TOLerance(real 1e-10) REPLACE HIGH(string) LOW(string) LEARN(name) DIMensions(integer 0)]
    local seeded = `"`high'`low'"' != ""
    if `seeded' {
        if `"`high'"' == "" | `"`low'"' == "" {
            display as error "high() and low() are both needed"
            exit 198
        }
        if "`reference'`affinity'`rescaled'`direction'" != "" | `smooth' != 0 {
            display as error "high() and low() take neither reference(), affinity, rescaled(), smooth() nor direction()"
            exit 198
        }
        if !`dimensions' local dimensions 300
        if `dimensions' < 2 | `dimensions' > 1000 {
            display as error "dimensions() must be 2 to 1000"
            exit 198
        }
    }
    else if "`learn'" != "" | `dimensions' {
        display as error "learn() and dimensions() need high() and low()"
        exit 198
    }
    local scores = "`reference'" != ""
    if "`affinity'" != "" {
        if !`scores' | "`rescaled'" != "" | `smooth' != 0 {
            display as error "affinity needs reference() and takes neither rescaled() nor smooth()"
            exit 198
        }
        local scores 2
    }
    if !`scores' & ("`rescaled'" != "" | `smooth' != 0) {
        display as error "rescaled() and smooth() need reference()"
        exit 198
    }
    if `scores' & "`direction'" != "" {
        display as error "direction() is not allowed with reference(); the reference scores fix the direction"
        exit 198
    }
    if `smooth' < 0 | `maxiter' < 1 | `tolerance' <= 0 {
        display as error "smooth() must not be negative; maxiter() and tolerance() must be positive"
        exit 198
    }
    local made `generate' `se' `rescaled'
    local unique : list uniq made
    if `: word count `made'' != `: word count `unique'' {
        display as error "generate(), se() and rescaled() must differ"
        exit 198
    }
    if "`replace'" == "" {
        foreach v of local made {
            confirm new variable `v'
        }
    }
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    foreach v of local made {
        if inlist("`v'", "`text'", "`id'", "`reference'") {
            display as error "`v' is the text, identifier or reference variable"
            exit 198
        }
    }
    if `seeded' {
        local from `"`path'"'
        if "`learn'" != "" {
            _tx_object `learn', kind(dtm)
            local from `"`r(path)'"'
        }
    }
    marksample touse, novarlist
    local highwords : copy local high
    local lowwords : copy local low
    local firstdoc 0
    local seconddoc 0
    if "`direction'" != "" {
        local firstdoc : word 1 of `direction'
        local seconddoc : word 2 of `direction'
    }
    tempvar known theta error stretched
    if `scores' quietly generate double `known' = `reference'
    else quietly generate double `known' = .
    quietly generate double `theta' = .
    quietly generate double `error' = .
    quietly generate double `stretched' = .
    if `seeded' {
        global TX_HIGH : copy local highwords
        global TX_LOW : copy local lowwords
        capture noisily _tx_core `text' `id' `theta' `error' if `touse', request(lss) args(`"`from'"' `"`path'"' `dimensions')
        local failed = _rc
        macro drop TX_HIGH TX_LOW
        if `failed' exit `failed'
    }
    else _tx_core `text' `id' `known' `theta' `error' `stretched' if `touse', request(scale) ///
        args(`"`path'"' `c(processors)' `maxiter' "`tolerance'" `scores' `firstdoc' `seconddoc' "`smooth'")

    local n = `r(N)'
    local nterms = `r(N_terms)'
    if `seeded' & `n' == 2 {
        display as text "note: the positions are standardised over the documents scored; two documents always get " ///
            "-0.71 and 0.71, however much or little they differ"
    }
    if `scores' local nref = `r(N_reference)'
    else if !`seeded' {
        local ll = `r(ll)'
        local iterations = `r(iterations)'
        local converged = `r(converged)'
    }
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    if "`frame'" != "" {
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    local method = cond(`scores' == 2, "class affinity", cond(`scores', "Wordscores", cond(`seeded', "seed word", "Wordfish")))
    _tx_dropvar `generate'
    rename `theta' `generate'
    label variable `generate' `"`method' position (from `text')"'
    if "`se'" != "" {
        _tx_dropvar `se'
        rename `error' `se'
        label variable `se' "standard error of `generate'"
    }
    if "`rescaled'" != "" {
        _tx_dropvar `rescaled'
        rename `stretched' `rescaled'
        label variable `rescaled' "`generate' on the scale of `reference'"
    }
    display as text "documents: " as result `n' as text "   words: " as result `nterms' _continue
    if `scores' display as text "   reference documents: " as result `nref'
    else if `seeded' display ""
    else {
        display as text "   iterations: " as result `iterations'
        if !`converged' display as error "stopped before converging; raise maxiter()"
    }
    return scalar N = `n'
    return scalar N_terms = `nterms'
    if `scores' return scalar N_reference = `nref'
    else if !`seeded' {
        return scalar ll = `ll'
        return scalar iterations = `iterations'
        return scalar converged = `converged'
    }
end
