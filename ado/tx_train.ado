*! version 0.9.0
* Learns a category of documents from their words.
program define tx_train, rclass
    version 17.0
    mata: st_local("cmdline", "tx train" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    syntax [varname(default=none)] [if] [in], DTM(name) NAME(name) [METHod(string) WEIGHTing(string) UNIT PRIOR(string) BERNoulli ///
        SMOOTH(numlist >0) LAMbda(numlist >0) COST(numlist >0) MTRY(numlist integer >=0) TREES(integer 500) ///
        LEAF(integer 1) MAXDepth(integer 0) noBOOTstrap CV(integer 0) CVPredict(name) SEED(integer 1) ///
        FRAME(name) REPLACE ALpha(real 0) K(numlist integer >0) DIStance(string) DISTWeight ///
        ROUNDs(numlist integer >0) ETA(real .3) MINWeight(real 1) SEEDWords(string)]
    local seeds : copy local seedwords
    * semi-supervised: the classes are those of a seed word list, no hand-coded variable
    if `"`seeds'"' != "" {
        if "`varlist'`method'`weighting'`unit'`prior'`bernoulli'`lambda'`cost'`mtry'`k'`rounds'`cvpredict'`distance'`distweight'" != "" | `cv' | `alpha' {
            display as error "with seedwords(), give only dtm(), name(), smooth(), frame() and replace"
            exit 198
        }
        if "`smooth'" == "" local smooth 1
        if `: word count `smooth'' > 1 {
            display as error "with seedwords(), smooth() takes one value"
            exit 198
        }
        if `"`seeds'"' == "geography" {
            quietly findfile tx_geo_en.csv
            local seeds `"`r(fn)'"'
        }
        confirm file `"`seeds'"'
        _tx_frame `frame', `replace'
        _tx_object `dtm', kind(dtm)
        local path `"`r(path)'"'
        _tx_source `"`path'"'
        local text `r(text)'
        local id `r(id)'
        _tx_object `name', kind(clf) new `replace'
        local model `"`r(path)'"'
        marksample touse, novarlist
        _tx_core `text' `id' if `touse', request(seedtrain) args(`"`path'"' `"`model'"' `"`seeds'"' "`smooth'")
        local n = `r(N)'
        local seeded = `r(N_seeded)'
        local classes = `r(N_classes)'
        local nterms = `r(N_terms)'
        if "`frame'" != "" {
            tempname result
            _tx_table `result', columns(`r(columns)') widths(`r(widths)') rows(`r(rows)')
            capture frame drop `frame'
            frame rename `result' `frame'
        }
        local full method=seeded smooth=`smooth'
        mata: st_local("base", pathbasename(st_local("seeds")))
        _tx_prov stamp `"`seeds'"'
        local resources seed words `base' (checksum `r(checksum)')
        mata: st_global("TX_P_COMMAND", st_local("cmdline"))
        mata: st_global("TX_P_EFFECTIVE", st_local("full"))
        mata: st_global("TX_P_RESOURCES", st_local("resources"))
        _tx_prov write, object(`"`model'"') text(`text') id(`id') used(`touse') docs(`n') sources(`"`path'"')
        display as text "seed words: " as result `seeded' as text " of " as result `n' as text " documents hold one, " ///
            as result `classes' as text " classes, " as result `nterms' as text " words"
        return scalar N = `n'
        return scalar N_seeded = `seeded'
        return scalar N_classes = `classes'
        return scalar N_terms = `nterms'
        exit
    }
    if "`varlist'" == "" {
        display as error "name the variable with the classes, or give seedwords()"
        exit 100
    }
    if "`method'" == "" local method nb
    if !inlist("`method'", "nb", "logit", "svm", "forest", "knn", "boost") {
        display as error "method() is nb, logit, svm, forest, knn or boost"
        exit 198
    }
    if "`weighting'" == "" local weighting count
    if !inlist("`weighting'", "count", "prop", "binary", "log", "tfidf", "bns") {
        display as error "weighting() is count, prop, binary, log, tfidf or bns"
        exit 198
    }
    if "`prior'" == "" local prior uniform
    if !inlist("`prior'", "uniform", "docfreq", "termfreq") {
        display as error "prior() is uniform, docfreq or termfreq"
        exit 198
    }
    if "`method'" != "nb" & ("`bernoulli'" != "" | "`prior'" != "uniform" | "`smooth'" != "") {
        display as error "smooth(), prior() and bernoulli are options of method(nb)"
        exit 198
    }
    if !inlist("`method'", "logit", "boost") & "`lambda'" != "" {
        display as error "lambda() is an option of method(logit) and method(boost)"
        exit 198
    }
    if "`method'" != "svm" & "`cost'" != "" {
        display as error "cost() is an option of method(svm)"
        exit 198
    }
    if "`method'" != "forest" & ("`mtry'" != "" | `trees' != 500 | `leaf' != 1 | "`bootstrap'" != "") {
        display as error "mtry(), trees(), leaf() and nobootstrap are options of method(forest)"
        exit 198
    }
    if !inlist("`method'", "forest", "boost") & `maxdepth' != 0 {
        display as error "maxdepth() is an option of method(forest) and method(boost)"
        exit 198
    }
    if "`method'" != "logit" & `alpha' != 0 {
        display as error "alpha() is an option of method(logit)"
        exit 198
    }
    if "`method'" != "knn" & ("`k'" != "" | "`distance'" != "" | "`distweight'" != "") {
        display as error "k(), distance() and distweight are options of method(knn)"
        exit 198
    }
    if "`method'" != "boost" & ("`rounds'" != "" | `eta' != .3 | `minweight' != 1) {
        display as error "rounds(), eta() and minweight() are options of method(boost)"
        exit 198
    }
    if "`distance'" == "" local distance cosine
    if !inlist("`distance'", "cosine", "euclidean") {
        display as error "distance() is cosine or euclidean"
        exit 198
    }
    if `alpha' < 0 | `alpha' > 1 | `eta' <= 0 | `minweight' < 0 {
        display as error "alpha() is between 0 and 1, eta() positive and minweight() not negative"
        exit 198
    }
    local shrink 1
    if "`method'" == "boost" & "`lambda'" != "" {
        if `: word count `lambda'' > 1 {
            display as error "with method(boost) lambda() takes one value; rounds() may take several"
            exit 198
        }
        local shrink `lambda'
        local lambda
    }
    if `trees' < 1 | `leaf' < 1 | `maxdepth' < 0 | `cv' < 0 {
        display as error "trees() and leaf() must be positive; maxdepth() and cv() must not be negative"
        exit 198
    }
    local values `smooth'`lambda'`cost'`mtry'`k'`rounds'
    if "`values'" == "" local values = cond("`method'" == "forest", "0", cond("`method'" == "knn", "5", ///
        cond("`method'" == "boost", "100", "1")))
    if `: word count `values'' > 1 & !`cv' {
        display as error "choosing among several values needs cv()"
        exit 198
    }
    if "`cvpredict'" != "" {
        if !`cv' {
            display as error "cvpredict() needs cv()"
            exit 198
        }
        if "`replace'" == "" confirm new variable `cvpredict'
    }
    _tx_frame `frame', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    _tx_object `name', kind(clf) new `replace'
    local model `"`r(path)'"'
    if inlist("`cvpredict'", "`text'", "`id'", "`varlist'") {
        display as error "cvpredict() would overwrite the text, identifier or class variable"
        exit 198
    }
    marksample touse, strok
    marksample selected, novarlist

    * value labels travel with the model
    global TX_ARG
    local lbl : value label `varlist'
    if "`lbl'" != "" {
        quietly levelsof `varlist' if `touse', local(levels)
        foreach v of local levels {
            local t : label `lbl' `v'
            global TX_ARG `"${TX_ARG}`v'`=char(31)'`t'`=char(30)'"'
        }
    }
    local folds
    if "`cvpredict'" != "" {
        tempvar folds
        local type : type `varlist'
        if substr("`type'", 1, 3) == "str" quietly generate `type' `folds' = ""
        else quietly generate double `folds' = .
    }
    local boot = "`bootstrap'" == ""
    local near = "`distweight'" != ""
    local unit = "`unit'" != ""
    local bern = "`bernoulli'" != ""
    capture noisily _tx_core `text' `id' `varlist' `folds' if `touse', request(train) args(`"`path'"' `"`model'"' ///
        `method' `weighting' `unit' `prior' `bern' "`values'" `trees' `leaf' `maxdepth' `boot' `seed' `c(processors)' `cv' "`alpha'" `distance' `near' "`eta'" "`minweight'" "`shrink'")
    local rc = _rc
    macro drop TX_ARG
    if `rc' exit `rc'
    local n `r(N)'
    local k `r(N_classes)'
    local nterms `r(N_terms)'
    local chosen `r(chosen)'
    // 0.10000000000000001 is 0.1
    if real("`chosen'") < . local chosen = strofreal(real("`chosen'"), "%12.0g")
    local fit `r(fit)'
    local oob `r(oob)'
    if `cv' {
        local accuracy `r(accuracy)'
        local f1 `r(f1)'
        local tried `r(tried)'
        local cells `r(confusion)'
    }
    local classes `"`r(classes)'"'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows `r(rows)'
    if "`frame'" != "" {
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    local full method=`method' weighting=`weighting' unit=`unit' classvar=`varlist' cv=`cv' seed=`seed'
    if "`method'" == "nb" local full `full' smooth=`values' prior=`prior' bernoulli=`bern'
    if "`method'" == "logit" local full `full' lambda=`values' alpha=`alpha'
    if "`method'" == "svm" local full `full' cost=`values'
    if "`method'" == "forest" local full `full' mtry=`values' trees=`trees' leaf=`leaf' maxdepth=`maxdepth' bootstrap=`boot'
    if "`method'" == "knn" local full `full' k=`values' distance=`distance' distweight=`near'
    if "`method'" == "boost" local full `full' rounds=`values' eta=`eta' minweight=`minweight' lambda=`shrink' maxdepth=`maxdepth'
    if `cv' & `: word count `values'' > 1 local full `full' chosen=`chosen'
    local resources
    quietly count if `selected'
    local lacking = r(N)
    quietly count if `touse'
    local lacking = `lacking' - r(N)
    mata: st_global("TX_P_COMMAND", st_local("cmdline"))
    mata: st_global("TX_P_EFFECTIVE", st_local("full"))
    mata: st_global("TX_P_RESOURCES", st_local("resources"))
    _tx_prov write, object(`"`model'"') text(`text') id(`id') used(`touse') docs(`n') missing(`lacking') seed(`seed') sources(`"`path'"')

    * remember which variable the model learnt from, so that tx ppi and tx dsl can tell
    quietly checksum `"`model'"'
    local stamp `r(checksum)'_`r(filelen)'
    foreach v of varlist _all {
        local models : char `v'[tx_trained]
        local others : list models - stamp
        if "`others'" != "`models'" char `v'[tx_trained] `others'
        local models : char `v'[tx_cvof]
        local others : list models - stamp
        if "`others'" != "`models'" char `v'[tx_cvof] `others'
    }
    local models : char `varlist'[tx_trained]
    char `varlist'[tx_trained] `models' `stamp'
    if "`cvpredict'" != "" {
        _tx_dropvar `cvpredict'
        rename `folds' `cvpredict'
        char `cvpredict'[tx_cvof] `stamp'
        char `cvpredict'[tx_trained]
        if "`lbl'" != "" label values `cvpredict' `lbl'
        label variable `cvpredict' "`varlist' predicted by cross-validation"
    }
    local what = cond("`method'" == "nb", "naive Bayes", cond("`method'" == "logit", "logistic regression", ///
        cond("`method'" == "svm", "support vector machine", cond("`method'" == "forest", "random forest", ///
        cond("`method'" == "knn", "nearest neighbours", "boosted trees")))))
    if "`method'" == "logit" & `alpha' > 0 local what "elastic net logistic regression"
    display as text "`what': " as result `n' as text " documents, " as result `k' as text " classes, " ///
        as result `nterms' as text " words"
    display as text "share right on the documents learnt from: " as result %5.3f `fit' ///
        as text " (flattering; see cv())"
    if "`method'" == "forest" & "`oob'" != "." display as text "share right out of bag: " as result %5.3f `oob'
    if `cv' {
        if `: word count `values'' > 1 {
            local option = cond("`method'" == "nb", "smooth", cond("`method'" == "logit", "lambda", ///
                cond("`method'" == "svm", "cost", cond("`method'" == "forest", "mtry", ///
                cond("`method'" == "knn", "k", "rounds")))))
            forvalues i = 1/`: word count `values'' {
                display as text "  `option'(" as result "`: word `i' of `values''" as text "): " ///
                    as result %5.3f `: word `i' of `tried''
            }
            display as text "chosen: `option'(" as result "`chosen'" as text ")"
        }
        display as text "`cv'-fold cross-validation: share right " as result %5.3f `accuracy' ///
            as text ", macro F1 " as result %5.3f `f1'
        tempname confusion
        matrix `confusion' = J(`k', `k', 0)
        local i 0
        forvalues a = 1/`k' {
            forvalues b = 1/`k' {
                local ++i
                matrix `confusion'[`a', `b'] = `: word `i' of `cells''
            }
        }
        local names
        forvalues a = 1/`k' {
            local names `names' c`a'
        }
        matrix rownames `confusion' = `names'
        matrix colnames `confusion' = `names'
        display as text _newline "true class (rows) by predicted class (columns):"
        local rest `"`classes'"'
        forvalues a = 1/`k' {
            gettoken one rest : rest, parse("`=char(30)'")
            gettoken skip rest : rest, parse("`=char(30)'")
            display as text "  c`a' = " as result `"`one'"'
        }
        matlist `confusion', border(none) format(%8.0f)
        return matrix confusion = `confusion'
        return scalar accuracy = `accuracy'
        return scalar f1 = `f1'
    }
    return scalar N = `n'
    return scalar N_classes = `k'
    return scalar N_terms = `nterms'
    return scalar fit = `fit'
    if "`oob'" != "." return scalar oob = `oob'
    return scalar chosen = `chosen'
end
