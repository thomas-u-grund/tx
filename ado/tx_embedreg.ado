*! version 0.9.0
* Embedding regression: how the use of a word differs with what is known about the documents.
*   tx embedreg word [word ...] [if] [in], tokens(name) vectors(frame) [by(varlist) ...]
program define tx_embedreg, rclass
    version 17.0
    syntax anything(name=words id="word") [if] [in], TOKens(name) VECtors(name) [BY(varlist fv numeric) ///
        Window(integer 6) noTRANSform MINCount(integer 5) PERMutations(integer 1000) SEED(integer 1) ///
        NEARest(integer 10) Level(cilevel) FRAME(name) REPLACE CLuster(varname) OCCurrences ///
        NEARVars(string) NEARMin(integer 0) COMPare(string asis) MINDocs(integer 0)]
    if `nearmin' < 0 | `mindocs' < 0 {
        display as error "nearmin() and mindocs() must not be negative"
        exit 198
    }
    if `"`nearvars'"' != "" & ("`by'" == "" | "`frame'" == "") {
        display as error "nearvars() goes with by() and frame()"
        exit 198
    }
    if (`nearmin' | `"`compare'"' != "") & "`by'" != "" & "`frame'" == "" {
        display as error "with by(), nearmin() and compare() go with frame()"
        exit 198
    }
    if `mindocs' & "`by'" == "" {
        display as error "mindocs() goes with by()"
        exit 198
    }
    if "`cluster'" != "" & "`occurrences'" != "" {
        display as error "give cluster() or occurrences, not both"
        exit 198
    }
    if "`cluster'`occurrences'" != "" & "`by'" == "" {
        display as error "cluster() and occurrences go with by()"
        exit 198
    }
    if `window' < 1 | `window' > 100 | `mincount' < 1 | `permutations' < 0 | `permutations' > 100000 | ///
        `seed' < 0 | `nearest' < 1 {
        display as error "window() must be 1 to 100, mincount() and nearest() positive, permutations() 0 to 100000, seed() not negative"
        exit 198
    }
    local words : list clean words
    local words `words'
    _tx_frame `frame', `replace'
    _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'

    confirm frame `vectors'
    tempfile kept
    frame `vectors' {
        capture confirm string variable word
        local bad = _rc
        capture confirm numeric variable v1
        if _rc | `bad' {
            display as error "frame `vectors' does not hold word vectors"
            exit 459
        }
        local columns v1
        local k 2
        capture confirm numeric variable v2, exact
        while !_rc {
            local columns `columns' v`k'
            local ++k
            capture confirm numeric variable v`k', exact
        }
        _tx_core word `columns', request(keepvectors) args(`"`kept'"')
    }

    marksample touse, novarlist
    * what is permuted and left out together: occurrences (0), documents (1), clusters of documents (2)
    local unit = cond("`occurrences'" != "", 0, 1)
    local clusters
    if "`cluster'" != "" {
        markout `touse' `cluster', strok
        local unit 2
    }
    local xvars
    local names
    local facvars
    local dropped
    if "`by'" != "" {
        markout `touse' `by'
        * the occurrences of each document: what can be estimated depends on the documents that hold the word
        tempvar found
        quietly generate double `found' = 0
        global TX_ARG : copy local words
        capture noisily _tx_core `text' `id' `found' if `touse', request(embedcount) args(`"`path'"' `"`kept'"' `window')
        local failed = _rc
        macro drop TX_ARG
        if `failed' == 198 display as error "tx: the plugin is older than these files; restart Stata, and type tx install if that does not help"
        if `failed' exit `failed'
        fvexpand `by' if `touse'
        foreach t in `r(varlist)' {
            _ms_parse_parts `t'
            if "`r(type)'" == "factor" local facvars `facvars' `r(name)'
        }
        local facvars : list uniq facvars
    }
    if "`cluster'" != "" {
        tempvar clusters
        quietly egen long `clusters' = group(`cluster') if `touse'
    }
    if "`by'" != "" {
        * mindocs(): leave out the documents of levels that too few documents (clusters, occurrences) with the word have
        local changed = `mindocs' > 0
        while `changed' {
            local changed 0
            foreach v of local facvars {
                quietly levelsof `v' if `touse' & `found' > 0, local(levels)
                foreach l of local levels {
                    _tx_embedreg_units `touse' `found' `unit' "`clusters'" `v' == `l'
                    if r(units) < `mindocs' {
                        quietly replace `touse' = 0 if `v' == `l'
                        local dropped `dropped' `l'.`v'
                        local changed 1
                    }
                }
            }
        }
        quietly count if `touse' & `found' > 0
        if !r(N) {
            display as error "no document with the word is left"
            exit 2000
        }
        * levels that no document with the word has
        local absent
        foreach v of local facvars {
            quietly levelsof `v' if `touse', local(levels)
            foreach l of local levels {
                quietly count if `touse' & `found' > 0 & `v' == `l'
                if !r(N) local absent `absent' `l'.`v'
            }
        }
        quietly count if `touse' & `found' > 0
        if r(N) < 2 {
            display as error "the word occurs in only one document or cluster"
            exit 459
        }
        * whether anything of by() can be estimated from all documents
        quietly _rmcoll `by' if `touse', expand
        local whole 0
        foreach t in `r(varlist)' {
            _ms_parse_parts `t'
            if !r(omit) local ++whole
        }
        _rmcoll `by' if `touse' & `found' > 0, expand
        local terms `r(varlist)'
        fvrevar `terms' if `touse'
        local all `r(varlist)'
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
    }
    local p : word count `xvars'
    if "`by'" != "" & !`p' {
        if `whole' {
            display as error "the variables of by() do not differ among the documents with the word"
            exit 498
        }
    }
    * what is permuted and left out together: occurrences (0), documents (1), clusters of documents (2)
    local unit = cond("`occurrences'" != "", 0, 1)
    local clusters
    if "`cluster'" != "" {
        markout `touse' `cluster', strok
        tempvar clusters
        quietly egen long `clusters' = group(`cluster') if `touse'
        local unit 2
    }
    * columns that rest on a single document: the jackknife cannot leave it out, so there is no standard error
    local lone
    local few
    local thin
    if `p' {
        * factor levels with few documents; a lone base level takes all levels of its variable with it
        foreach v of local facvars {
            quietly levelsof `v' if `touse' & `found' > 0, local(levels)
            foreach l of local levels {
                _tx_embedreg_units `touse' `found' `unit' "`clusters'" `v' == `l'
                if r(units) < 5 local thin `thin' `l'.`v' (`r(units)')
                if r(units) < 2 {
                    local base 1
                    foreach t of local names {
                        _ms_parse_parts `t'
                        if "`r(type)'" == "factor" & "`r(name)'" == "`v'" & "`r(level)'" == "`l'" local base 0
                    }
                    if `base' local lone `lone' `v'
                }
            }
        }
        forvalues j = 1/`p' {
            local x : word `j' of `xvars'
            local name : word `j' of `names'
            capture assert inlist(`x', 0, 1) if `touse' & `found' > 0
            local single 0
            if !_rc {
                _tx_embedreg_units `touse' `found' `unit' "`clusters'" `x' == 1
                local ones = r(units)
                _tx_embedreg_units `touse' `found' `unit' "`clusters'" `x' == 0
                local single = `ones' < 2 | r(units) < 2
            }
            _ms_parse_parts `name'
            if "`r(type)'" == "factor" {
                if `: list posof "`r(name)'" in lone' local single 1
            }
            if `single' local few `few' `j'
        }
    }
    * the covariates whose neighbours are listed: all, or those of nearvars(); none without a frame to hold them
    local near 0
    if `p' {
        local near
        forvalues j = 1/`p' {
            local name : word `j' of `names'
            _ms_parse_parts `name'
            local var `r(name)'
            local take = `"`nearvars'"' == ""
            foreach w of local nearvars {
                local w = regexr("`w'", "^[ic]\.", "")
                if "`w'" == "`name'" | "`w'" == "`var'" local take 1
            }
            if `take' & "`frame'" != "" local near `near' `j'
        }
        if `"`nearvars'"' != "" & "`near'" == "" {
            display as error "nearvars(): none of these is among the variables of by()"
            exit 198
        }
    }
    local b -
    if `p' {
        tempname coefficients
        frame `vectors' {
            local dims 0
            capture confirm numeric variable v1, exact
            while !_rc {
                local ++dims
                capture confirm numeric variable v`=`dims' + 1', exact
            }
        }
        matrix `coefficients' = J(`p' + 1, `dims', .)
        local b `coefficients'
    }
    global TX_ARG : copy local words
    global TX_NEAR `near'
    global TX_COMPARE `compare'
    capture noisily _tx_core `text' `id' `xvars' `clusters' if `touse', request(embedreg) args(`"`path'"' `"`kept'"' ///
        `window' `=("`transform'" == "")' `mincount' `permutations' `seed' `nearest' `p' `unit' `nearmin' `b')
    local failed = _rc
    macro drop TX_ARG TX_NEAR TX_COMPARE
    if `failed' == 198 display as error "tx: the plugin is older than these files; restart Stata, and type tx install if that does not help"
    if `failed' exit `failed'

    local n = `r(N)'
    local documents = `r(N_docs)'
    local dim = `r(dim)'
    local mapped = `r(N_map)'
    local groups = `r(groups)'
    local units = `r(N_clust)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    tempname table
    if `p' {
        matrix `table' = J(`p', 5, .)
        forvalues j = 1/`p' {
            matrix `table'[`j', 1] = `r(norm_`j')'
            matrix `table'[`j', 2] = `r(se_`j')'
            local crit = invttail(`groups' - 1, (100 - `level') / 200)
            matrix `table'[`j', 3] = `table'[`j', 1] - `crit' * `table'[`j', 2]
            matrix `table'[`j', 4] = `table'[`j', 1] + `crit' * `table'[`j', 2]
            matrix `table'[`j', 5] = `r(p_`j')'
        }
        matrix colnames `table' = norm se lower upper p
        matrix rownames `table' = `names'
        foreach j of local few {
            forvalues c = 2/4 {
                matrix `table'[`j', `c'] = .
            }
        }
        matrix rownames `coefficients' = `names' _cons
        local vs
        forvalues c = 1/`dims' {
            local vs `vs' v`c'
        }
        matrix colnames `coefficients' = `vs'
    }
    tempname result
    if `rows' {
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        * as wide as the longest name: a list for many covariates and many words is long
        local longest 1
        foreach name of local names {
            local longest = max(`longest', strlen("`name'"))
        }
        frame `result' {
            label define _tx_at 0 "low" 1 "high"
            label values at _tx_at
            rename term number
            quietly generate str`longest' term = ""
            forvalues j = 1/`p' {
                local name : word `j' of `names'
                quietly replace term = "`name'" if number == `j'
            }
            quietly compress term
            order term at rank word cosine difference
            drop number
        }
    }
    else {
        frame create `result' str1 term byte at double rank str1 word double(cosine difference)
    }

    display as text "occurrences: " as result `n' as text "   in documents: " as result `documents' ///
        as text "   dimensions: " as result `dim' _continue
    if `mapped' display as text "   map estimated from " as result `mapped' as text " words"
    else {
        display ""
        if "`transform'" == "" display as text "note: too few words to estimate the map; plain means of the context vectors are used"
    }
    if !`p' {
        display as text _newline "nearest words:" _continue
        frame `result' {
            forvalues i = 1/`=_N' {
                display as result " " word[`i'] _continue
            }
        }
        display ""
    }
    else {
        local what = cond(`unit' == 0, "occurrences", cond(`unit' == 1, "documents", "clusters of `cluster'"))
        display as text "permuted and left out together: " as result `units' as text " `what'"
        display as text _newline %20s "variable" %12s "norm" %11s "std. err." %22s "[`level'% conf. interval]" %8s "p"
        forvalues j = 1/`p' {
            local name : word `j' of `names'
            * four decimals, or an exponent where they would show nothing
            local size 0
            forvalues c = 1/4 {
                if `table'[`j', `c'] < . local size = max(`size', abs(`table'[`j', `c']))
            }
            local small = `size' > 0 & `size' < .001
            local f = cond(`small', "%12.3e", "%12.4f")
            local g = cond(`small', "%11.3e", "%11.4f")
            display as text %20s abbrev("`name'", 20) as result `f' `table'[`j', 1] `g' `table'[`j', 2] ///
                `g' `table'[`j', 3] `g' `table'[`j', 4] %8.3f `table'[`j', 5]
        }
        display as text "norm: squared length of the coefficient vector, less what chance alone would give"
        if "`dropped'" != "" display as text "note: mindocs(`mindocs'): documents of these levels are left out: `dropped'"
        if "`absent'" != "" display as text "note: no document with the word has these levels: `absent'"
        if "`thin'" != "" display as text "note: levels with the word in fewer than 5 documents or clusters (number): `thin';" ///
            " their norms are unreliable (see mindocs())"
        if "`few'" != "" display as text "note: standard errors and intervals are missing where an estimate rests on a single document or cluster"
    }
    if "`frame'" != "" {
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    return scalar N = `n'
    return scalar N_docs = `documents'
    return scalar N_dim = `dim'
    return scalar N_map = `mapped'
    if `p' {
        return scalar N_clust = `units'
        return matrix table = `table'
        return matrix b = `coefficients'
    }
end

* the documents, clusters or occurrences with the word for which the condition holds
program define _tx_embedreg_units, rclass
    version 17.0
    gettoken touse 0 : 0
    gettoken found 0 : 0
    gettoken unit 0 : 0
    gettoken clusters 0 : 0
    if `unit' == 0 {
        quietly summarize `found' if `touse' & (`0'), meanonly
        return scalar units = cond(r(N), r(sum), 0)
    }
    else if `unit' == 1 {
        quietly count if `touse' & `found' > 0 & (`0')
        return scalar units = r(N)
    }
    else {
        tempvar one
        quietly egen byte `one' = tag(`clusters') if `touse' & `found' > 0 & (`0')
        quietly count if `one' == 1
        return scalar units = r(N)
    }
end
