*! version 0.9.0
* What tx stm and tx lda share.
program define _tx_stm, rclass
    version 17.0
    gettoken mode 0 : 0
    * the command as typed, from tx lda or tx stm, for the record of a saved model
    mata: st_local("cmdline", st_global("TX_P_TYPED"))
    macro drop TX_P_TYPED
    syntax [if] [in], DTM(name) [K(integer 0) SEEDWords(string) RESIDual(integer 0) SEEDWeight(real -9) PREValence(varlist fv numeric) GENerate(name) FRAME(name) ///
        NAME(name) TOP(integer 10) MAXITer(integer 0) TOLerance(real 0) HELDout SEED(integer 1) REPLACE ALpha(real 0) ///
        METHod(string) BURNin(integer -9) ETA(real -1) NOOPTimize RESPonse(varname numeric) FITted(name) STABility(integer 0) CONTent(varname) KAPpa(string) GAMMAPrior(string) SIGMAprior(real 0) INIT(string) SEQuence(varname) GAMMA(real 0.5) TIME(varname numeric) STATEs(integer 0)]
    local seeds : copy local seedwords
    * -9: not given. eta() is -1 when not given, filled in below
    local burned = `burnin' != -9
    local etagiven = `eta' != -1
    local weighted = `seedweight' != -9
    if !`burned' local burnin 200
    if !`weighted' local seedweight .01
    local ordered = "`sequence'`time'" != ""
    if `ordered' {
        if "`mode'" != "lda" | ("`sequence'" != "" & "`time'" != "") | "`response'`content'" != "" | `"`prevalence'"' != "" | `stability' {
            display as error "sequence() and time() belong to tx lda, one at a time, without response(), prevalence() or stability()"
            exit 198
        }
        if "`time'" != "" & (`"`seeds'"' == "" | "`method'" != "keyword" | `states' < 2) {
            display as error "time() needs seedwords(), method(keyword) and states() of 2 or more"
            exit 198
        }
        if `gamma' < 0 | `gamma' > 1 {
            display as error "gamma() is 0 to 1"
            exit 198
        }
        if `"`seeds'"' == "" {
            if "`method'" == "" local method gibbs
            if "`method'" != "gibbs" {
                display as error "sequence() needs method(gibbs)"
                exit 198
            }
            * held fixed, as in the R package seededlda
            if !`alpha' local alpha = .5
            if `eta' == -1 local eta = .1
            local nooptimize nooptimize
        }
    }
    else if `states' | `gamma' != .5 {
        display as error "states() goes with time(), gamma() with sequence()"
        exit 198
    }
    if "`mode'" != "stm" & ("`gammaprior'`init'" != "" | `sigmaprior') {
        display as error "gammaprior(), sigmaprior() and init() belong to tx stm"
        exit 198
    }
    if "`gammaprior'" == "" local gammaprior pooled
    if "`init'" == "" local init spectral
    local inits spectral lda random
    local start : list posof "`init'" in inits
    if !inlist("`gammaprior'", "pooled", "l1") | !`start' | `sigmaprior' < 0 | `sigmaprior' > 1 {
        display as error "gammaprior() is pooled or l1, init() spectral, lda or random, sigmaprior() 0 to 1"
        exit 198
    }
    local start = `start' - 1
    if "`gammaprior'" == "l1" & `"`prevalence'"' == "" {
        display as error "gammaprior(l1) needs prevalence()"
        exit 198
    }
    * guided topics: one topic per category of the seed words, and residual() free ones
    local guide
    if `"`seeds'"' != "" {
        if "`mode'" != "lda" {
            display as error "seedwords() belongs to tx lda"
            exit 198
        }
        confirm file `"`seeds'"'
        local guide = cond("`method'" == "", "seeded", "`method'")
        if !inlist("`guide'", "seeded", "keyword") {
            display as error "with seedwords(), method() is seeded or keyword"
            exit 198
        }
        if `k' | "`response'" != "" | `stability' | `residual' < 0 | `seedweight' <= 0 {
            display as error "with seedwords(), leave out k(), response() and stability(); residual() is 0 or more, seedweight() positive"
            exit 198
        }
        _tx_core, request(categories) args(`"`seeds'"')
        local seednames `r(categories)'
        local k = `: word count `seednames'' + `residual'
        forvalues j = 1/`residual' {
            local seednames `seednames' other`j'
        }
        local method gibbs
    }
    else if `residual' | "`method'" == "seeded" | "`method'" == "keyword" {
        display as error "residual() and method(seeded) or method(keyword) need seedwords()"
        exit 198
    }
    if "`method'" == "biterm" {
        if "`mode'" != "lda" | "`response'`nooptimize'`heldout'" != "" {
            display as error "method(biterm) belongs to tx lda, without response(), nooptimize or heldout"
            exit 198
        }
        local guide biterm
        local method gibbs
        if !`alpha' & `k' > 0 local alpha = 50 / `k'
    }
    if `k' < 2 | `k' > 500 | `top' < 1 | `maxiter' < 0 | `tolerance' < 0 | `seed' < 0 {
        display as error "k() must be 2 to 500, top() positive, maxiter(), tolerance() and seed() not negative"
        exit 198
    }
    if `alpha' < 0 {
        display as error "alpha() must be positive"
        exit 198
    }
    if "`mode'" == "stm" & `alpha' {
        display as error "alpha() belongs to tx lda"
        exit 198
    }
    if "`method'" == "" local method = cond("`response'" != "", "gibbs", "vem")
    if !inlist("`method'", "vem", "gibbs") {
        display as error "method() is vem or gibbs"
        exit 198
    }
    local gibbs = "`method'" == "gibbs"
    if !`gibbs' & (`burned' | `etagiven') {
        display as error "eta() and burnin() need sampling: tx lda with method(gibbs); they do nothing with method(vem)"
        exit 198
    }
    if `gibbs' & `tolerance' {
        display as error "tolerance() belongs to method(vem); sampling runs for maxiter() iterations"
        exit 198
    }
    if `weighted' & `"`seeds'"' == "" {
        display as error "seedweight() needs seedwords()"
        exit 198
    }
    if "`mode'" == "stm" & (`gibbs' | "`response'`fitted'" != "" | `stability' | "`nooptimize'" != "") {
        display as error "method(), response(), fitted(), stability() and nooptimize belong to tx lda"
        exit 198
    }
    if !`gibbs' & ("`response'`nooptimize'" != "" | `stability') {
        display as error "response(), stability() and nooptimize need method(gibbs)"
        exit 198
    }
    if "`mode'" == "lda" & "`content'" != "" {
        display as error "content() belongs to tx stm"
        exit 198
    }
    if "`kappa'" != "" & ("`content'" == "" | !inlist("`kappa'", "l1", "jeffreys")) {
        display as error "kappa() is l1 or jeffreys, and needs content()"
        exit 198
    }
    local jeffreys = "`kappa'" == "jeffreys"
    if "`fitted'" != "" & "`response'" == "" {
        display as error "fitted() needs response()"
        exit 198
    }
    if `burnin' < 0 | (`eta' <= 0 & `eta' != -1) | `stability' == 1 | `stability' < 0 | `stability' > 100 {
        display as error "burnin() must not be negative, eta() positive, stability() 0 or 2 to 100"
        exit 198
    }
    * seeded LDA with the priors of the R package seededlda, held fixed; the other samplers estimate alpha
    if `eta' == -1 local eta = cond("`guide'" == "seeded", .1, .01)
    if "`guide'" == "seeded" & !`alpha' local alpha = .5
    local supervised = "`response'" != ""
    local runs = max(1, `stability')
    if "`generate'" == "" local generate topic
    local made
    forvalues j = 1/`k' {
        if "`replace'" == "" confirm new variable `generate'`j'
        local made `made' `generate'`j'
    }
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local object `"`r(path)'"'
    _tx_source `"`object'"'
    local text `r(text)'
    local id `r(id)'
    foreach v of local made {
        if inlist("`v'", "`text'", "`id'") {
            display as error "`v' is the text or identifier variable"
            exit 198
        }
    }
    local saved
    if "`name'" != "" {
        _tx_object `name', kind(stm) new `replace'
        local saved `"`r(path)'"'
    }
    if "`fitted'" != "" & "`replace'" == "" confirm new variable `fitted'
    foreach v in `fitted' {
        if inlist("`v'", "`text'", "`id'", "`response'") {
            display as error "`v' is already in use"
            exit 198
        }
    }
    marksample touse, novarlist
    marksample selected, novarlist
    if `supervised' markout `touse' `response'
    // the groups of the content covariate, numbered from 1
    local grouped = "`content'" != ""
    local group
    local levels
    if `grouped' {
        markout `touse' `content', strok
        tempvar group
        quietly egen long `group' = group(`content') if `touse'
        quietly summarize `group', meanonly
        local groups = r(max)
        if r(N) == 0 | `groups' < 2 | `groups' > 20 {
            display as error "content() needs a variable with 2 to 20 values"
            exit 198
        }
        forvalues g = 1/`groups' {
            quietly levelsof `content' if `group' == `g', local(value) clean
            capture confirm numeric variable `content'
            if !_rc {
                local value : label (`content') `value'
            }
            local levels`g' `"`value'"'
        }
    }
    local supervised = cond(`grouped', 2, `supervised')
    if `ordered' {
        markout `touse' `sequence' `time', strok
        tempvar group
        quietly egen long `group' = group(`sequence'`time') if `touse'
        local supervised = cond("`sequence'" != "", 3, 4)
    }

    local xvars
    local xnames _cons
    if `"`prevalence'"' != "" {
        markout `touse' `prevalence'
        _rmcoll `prevalence' if `touse', expand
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
                local xnames `xnames' `t'
            }
        }
    }
    local p : word count `xvars'
    local out
    forvalues j = 1/`k' {
        tempvar t`j'
        quietly generate double `t`j'' = .
        local out `out' `t`j''
    }
    local fit
    if `supervised' == 1 {
        tempvar fit
        quietly generate double `fit' = .
    }
    if `"`saved'"' == "" {
        tempfile unused
        local saved `"`unused'"'
    }
    local lda = "`mode'" == "lda"
    local held = "`heldout'" != ""
    local optimise = "`nooptimize'" == "" & !inlist("`guide'", "seeded", "biterm")
    global TX_SEEDS
    global TX_GUIDE `guide'
    global TX_WEIGHT `seedweight'
    if `"`seeds'"' != "" global TX_SEEDS : copy local seeds
    capture noisily _tx_core `text' `id' `xvars' `response' `group' `out' `fit' if `touse', request(stm) ///
        args(`"`object'"' `"`saved'"' `c(processors)' `k' `maxiter' "`tolerance'" `lda' `p' `held' `seed' `top' "`alpha'" ///
        `gibbs' `burnin' `optimise' `runs' `supervised' "`eta'" `jeffreys' ///
        `="`gammaprior'" == "l1"' "`sigmaprior'" `start' "`gamma'" `states')
    local failed = _rc
    macro drop TX_SEEDS TX_GUIDE TX_WEIGHT
    if `failed' exit `failed'

    if "`name'" != "" {
        * the results of the plugin are kept aside: count clears r()
        local alpha_fit = r(alpha)
        tempname results
        _return hold `results'
        tempvar usedmodel
        quietly generate byte `usedmodel' = `touse' & !missing(`t1')
        quietly count if `selected'
        local lacking = r(N)
        quietly count if `touse'
        local lacking = `lacking' - r(N)
        local full method=`method' k=`k' maxiter=`=cond(`maxiter', `maxiter', cond(`lda', 1000, 500))' tolerance=`=cond(`tolerance', "`tolerance'", cond(`lda', "1e-4", "1e-5"))' seed=`seed' top=`top' heldout=`held' threads=`c(processors)'
        if `lda' local full `full' alpha=`=cond(`alpha', "`alpha'", "estimated")' alpha_used=`alpha_fit' optimise=`optimise'
        if `gibbs' local full `full' guide=`=cond("`guide'" == "", "none", "`guide'")' eta=`eta' burnin=`burnin' stability=`stability' response=`=cond("`response'" == "", "none", "`response'")'
        if `"`seeds'"' != "" local full `full' residual=`residual' seedweight=`seedweight'
        if "`sequence'`time'" != "" local full `full' sequence=`sequence' time=`time' gamma=`gamma' states=`states'
        if "`mode'" == "stm" local full `full' content=`=cond("`content'" == "", "none", "`content'")' kappa=`=cond("`kappa'" == "", "l1", "`kappa'")' gammaprior=`gammaprior' sigmaprior=`sigmaprior' init=`init'
        if `"`prevalence'"' != "" local full `full' prevalence=`prevalence'
        local resources
        if `"`seeds'"' != "" {
            mata: st_local("base", pathbasename(st_local("seeds")))
            _tx_prov stamp `"`seeds'"'
            local resources seed words `base' (checksum `r(checksum)')
        }
        mata: st_global("TX_P_COMMAND", st_local("cmdline"))
        mata: st_global("TX_P_EFFECTIVE", st_local("full"))
        mata: st_global("TX_P_RESOURCES", st_local("resources"))
        _tx_prov write, object(`"`saved'"') text(`text') id(`id') used(`usedmodel') missing(`lacking') seed(`seed') sources(`"`object'"')
        _return restore `results'
    }
    local n = `r(N)'
    local nterms = `r(N_terms)'
    tempname statematrix statealpha
    if "`time'" != "" {
        local periods = `r(periods)'
        matrix `statematrix' = J(`periods', 2, .)
        forvalues t = 1/`periods' {
            local pair `r(state_`t')'
            matrix `statematrix'[`t', 1] = `: word 1 of `pair''
            matrix `statematrix'[`t', 2] = `: word 2 of `pair''
        }
        matrix `statealpha' = J(`states', `k', .)
        forvalues s = 1/`states' {
            forvalues j = 1/`k' {
                matrix `statealpha'[`s', `j'] = `r(salpha_`s'_`j')'
            }
        }
    }
    tempname lambda
    if "`guide'" != "" & `p' {
        matrix `lambda' = J(`k', `p' + 1, .)
        forvalues j = 1/`k' {
            forvalues a = 0/`p' {
                matrix `lambda'[`j', `a' + 1] = `r(prevalence_`j'_`a')'
            }
        }
    }
    local iterations = `r(iterations)'
    local converged = `r(converged)'
    local bound = `r(bound)'
    local alpha_used = `r(alpha)'
    local heldll = `r(heldout)'
    local perplexity = `r(perplexity)'
    tempname alphas coefficients stable
    if `gibbs' {
        local eta_used = `r(eta)'
        matrix `alphas' = J(`k', 1, .)
        matrix `coefficients' = J(`k', 1, .)
        matrix `stable' = J(`k', 1, .)
        forvalues j = 1/`k' {
            matrix `alphas'[`j', 1] = `r(alpha_`j')'
            if `supervised' == 1 matrix `coefficients'[`j', 1] = `r(coefficient_`j')'
            if `stability' matrix `stable'[`j', 1] = `r(stability_`j')'
            if "`guide'" == "keyword" local key`j' = `r(keyword_share_`j')'
        }
        local residual = `r(residual)'
    }
    local lost `r(lost)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    tempname share coherence exclusivity
    matrix `share' = J(`k', 1, .)
    matrix `coherence' = J(`k', 1, .)
    matrix `exclusivity' = J(`k', 1, .)
    forvalues j = 1/`k' {
        local words`j' `"`r(words_`j')'"'
        matrix `share'[`j', 1] = `r(share_`j')'
        matrix `coherence'[`j', 1] = `r(coherence_`j')'
        matrix `exclusivity'[`j', 1] = `r(exclusivity_`j')'
    }
    if "`frame'" != "" {
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        if `grouped' {
            frame `result' {
                label define _tx_group 0 "all"
                forvalues g = 1/`groups' {
                    label define _tx_group `g' `"`levels`g''"', add
                }
                label values group _tx_group
                order group
            }
        }
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    forvalues j = 1/`k' {
        _tx_dropvar `generate'`j'
        rename `t`j'' `generate'`j'
        local name : word `j' of `seednames'
        if "`name'" == "" local name `j'
        label variable `generate'`j' `"topic `name': `words`j''"'
    }

    // a model with more topics, fitted before, leaves variables that would pass for topics of this one
    if "`replace'" != "" {
        forvalues j = `=`k' + 1'/500 {
            capture confirm variable `generate'`j', exact
            if _rc continue, break
            if substr("`: variable label `generate'`j''", 1, 6) != "topic " continue, break
            _tx_dropvar `generate'`j'
        }
    }

    // how the topics' proportions go together across documents
    local made_vars
    forvalues j = 1/`k' {
        local made_vars `made_vars' `generate'`j'
    }
    tempname corr
    quietly correlate `made_vars'
    matrix `corr' = r(C)
    if "`fitted'" != "" {
        _tx_dropvar `fitted'
        rename `fit' `fitted'
        label variable `fitted' "`response' fitted from the topics"
    }

    display as text "documents: " as result `n' as text "   words: " as result `nterms' ///
        as text "   iterations: " as result `iterations' ///
        as text "   (from `text')"
    if !`converged' display as error "stopped before converging; raise maxiter()"
    display as text _newline "  topic  share  words"
    forvalues j = 1/`k' {
        local name : word `j' of `seednames'
        display as result %7.0f `j' %7.3f `share'[`j', 1] `"  `words`j''"' as text cond("`name'" == "", "", "  [`name']")
    }
    * guided topics that are not what they are called
    local lostnames
    local biggest 0
    if "`guide'" != "" {
        foreach j of local lost {
            local lostnames `lostnames' `: word `j' of `seednames''
        }
        forvalues j = 1/`k' {
            local biggest = max(`biggest', `share'[`j', 1])
        }
    }
    if "`lostnames'" != "" {
        * all of it as error: under quietly, only that is shown
        display as error _newline "warning: no seed word of `lostnames' is among the ten most probable words of its topic." _newline ///
            "         Do not read a topic as what you called it. See {help tx_lda##check:help tx lda}."
    }
    if "`guide'" != "" & `k' > 2 & `biggest' > .7 {
        display as error _newline "warning: one topic holds " %2.0f 100 * `biggest' ///
            "% of the words and the others are nearly empty: the fit has collapsed." _newline ///
            "         Try other seeds, fewer topics or longer documents. See {help tx_lda##check:help tx lda}."
    }
    if `supervised' == 1 {
        display as text _newline "  topic  coefficient of " as result "`response'"
        forvalues j = 1/`k' {
            display as result %7.0f `j' "  " %9.0g `coefficients'[`j', 1]
        }
    }
    if `stability' {
        display as text _newline "likeness to the closest topic of " `=`stability' - 1' " other starts (1 is the same):"
        forvalues j = 1/`k' {
            display as result %7.0f `j' %7.3f `stable'[`j', 1]
        }
    }
    if `lda' & !`gibbs' & !`alpha' & `alpha_used' > 1 {
        display as text _newline "note: alpha was estimated at " as result %4.2f `alpha_used' as text ///
            ", which spreads every document over all topics;" _newline ///
            "      if the topics look alike, hold it low, for example alpha(0.1)"
    }
    if "`time'" != "" {
        * the period numbers back to the values of time()
        forvalues t = 1/`periods' {
            quietly summarize `time' if `group' == `statematrix'[`t', 1], meanonly
            matrix `statematrix'[`t', 1] = r(min)
        }
        matrix colnames `statematrix' = `time' state
        matrix colnames `statealpha' = `seednames'
        display as text _newline "prior of the topics in each state:"
        matrix list `statealpha', noheader format(%9.4f)
        forvalues s = 1/`states' {
            local from
            forvalues t = 1/`periods' {
                if `statematrix'[`t', 2] == `s' {
                    if "`from'" == "" local from = `statematrix'[`t', 1]
                    local to = `statematrix'[`t', 1]
                }
            }
            display as text "state `s': `time' " as result "`from'" as text " to " as result "`to'"
        }
        return matrix states = `statematrix'
        return matrix state_alpha = `statealpha'
    }
    if `"`seeds'"' != "" & `p' {
        matrix colnames `lambda' = `xnames'
        matrix rownames `lambda' = `seednames'
        display as text _newline "coefficients b; the prior of a topic is exp(x'b):"
        matrix list `lambda', noheader format(%9.4f)
        return matrix prevalence = `lambda'
    }
    if `"`seeds'"' != "" {
        return local topics `seednames'
        return local lost `lostnames'
    }
    if "`guide'" == "keyword" {
        tempname keys
        matrix `keys' = J(`k', 1, .)
        forvalues j = 1/`k' {
            matrix `keys'[`j', 1] = `key`j''
        }
        return matrix keyword_share = `keys'
    }
    return scalar N = `n'
    return scalar N_terms = `nterms'
    return scalar k = `k'
    return scalar iterations = `iterations'
    return scalar converged = `converged'
    return scalar bound = `bound'
    if `lda' return scalar alpha = `alpha_used'
    if `held' return scalar heldout = `heldll'
    if `lda' return scalar perplexity = `perplexity'
    if `gibbs' {
        return scalar eta = `eta_used'
        return matrix alphas = `alphas'
        if `supervised' == 1 {
            return scalar residual = `residual'
            return matrix coefficients = `coefficients'
        }
        if `stability' return matrix stability = `stable'
    }
    return matrix corr = `corr'
    return matrix share = `share'
    return matrix coherence = `coherence'
    return matrix exclusivity = `exclusivity'
end
