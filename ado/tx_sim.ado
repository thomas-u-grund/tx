*! version 0.9.0
* Similarity of documents.
* With emb(name) in place of dtm(name), the vectors of tx embed are compared.
*   tx sim, dtm(name) to(id) generate(newvar)          each document against one
*   tx sim, dtm(name) frame(name) [top(#) min(#)]      nearest neighbours of every document
program define tx_sim, rclass
    version 17.0
    syntax [if] [in] [, DTM(name) EMB(name) TO(string) GENerate(name) FRAME(name) TOP(integer -9) MIN(string) MAX(string) ///
        WEIGHTing(string) MEASure(string) VECtors(name) FORCE REPLACE]
    if ("`dtm'" != "") == ("`emb'" != "") {
        display as error "give either dtm() or emb()"
        exit 198
    }
    if "`emb'" != "" & (!inlist("`weighting'", "", "count") | !inlist("`measure'", "", "cosine")) {
        display as error "embeddings are compared by cosine; weighting() and measure() do not apply"
        exit 198
    }
    if inlist("`measure'", "wmd", "rwmd") {
        if "`dtm'" == "" | "`vectors'" == "" | `"`to'"' == "" | "`frame'" != "" | "`weighting'`min'`max'" != "" {
            display as error "measure(`measure') takes dtm(), vectors(), to() and generate()"
            exit 198
        }
    }
    else if "`vectors'" != "" {
        display as error "vectors() goes with measure(wmd) or measure(rwmd)"
        exit 198
    }
    local scheme : copy local weighting
    if "`scheme'" == "" local scheme count
    if "`measure'" == "" local measure cosine
    if !inlist("`scheme'", "count", "prop", "binary", "log", "augmented", "tfidf", "bm25") {
        display as error "weighting() takes count, prop, binary, log, augmented, tfidf or bm25"
        exit 198
    }
    local distance = inlist("`measure'", "euclidean", "manhattan", "hellinger", "jensenshannon", "wmd", "rwmd")
    if !`distance' & !inlist("`measure'", "cosine", "jaccard", "dice", "correlation") {
        display as error "measure() takes cosine, jaccard, dice, correlation, euclidean, manhattan, hellinger, jensenshannon, wmd or rwmd"
        exit 198
    }
    if "`min'" != "" & `distance' | "`max'" != "" & !`distance' {
        display as error "min() goes with similarities and max() with distances"
        exit 198
    }
    if "`frame'" == "" & "`min'`max'" != "" {
        display as error "min() and max() go with frame()"
        exit 198
    }
    if "`frame'" == "" & `top' != -9 {
        display as error "top() goes with frame()"
        exit 198
    }
    if `top' == -9 local top 5
    if `distance' local min = cond("`max'" == "", "1e300", "`max'")
    else if "`min'" == "" local min 0
    capture confirm number `min'
    if _rc {
        display as error "min() and max() take a number"
        exit 198
    }
    if (`"`to'"' != "") == ("`frame'" != "") {
        display as error "give either to() with generate(), or frame()"
        exit 198
    }
    if "`emb'" != "" _tx_object `emb', kind(emb)
    else _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'

    if "`frame'" != "" {
        if "`generate'" != "" | `"`if'`in'"' != "" {
            display as error "generate(), if and in go with to()"
            exit 198
        }
        if `top' < 1 {
            display as error "top() must be at least 1"
            exit 198
        }
        _tx_frame `frame', `replace'
        local force = "`force'" != ""
        _tx_core, request(neighbours) args(`"`path'"' `scheme' `measure' `top' "`min'" `c(processors)' `force')
        local pairs = real("`r(N_pairs)'")
        local columns `r(columns)'
        local widths `r(widths)'
        local rows = `r(rows)'
        local numeric 0
        local id : char _dta[tx_id]
        if "`id'" != "" {
            capture confirm numeric variable `id', exact
            if !_rc local numeric 1
        }
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        if `numeric' frame `result': quietly destring docid other, replace
        capture frame drop `frame'
        frame rename `result' `frame'
        display as text "frame " as result "`frame'" as text ": " as result `pairs' as text " pairs"
        return scalar N_pairs = `pairs'
        exit
    }

    if "`generate'" == "" {
        display as error "to() needs generate()"
        exit 198
    }
    if "`replace'" == "" confirm new variable `generate'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    if inlist("`generate'", "`text'", "`id'") {
        display as error "generate() would overwrite the text or identifier variable"
        exit 198
    }
    * numeric identifiers are compared in the form the matrix holds them
    local wanted `"`to'"'
    capture confirm numeric variable `id'
    if !_rc {
        capture confirm number `to'
        if _rc {
            display as error "to() must be a value of `id'"
            exit 198
        }
        * a float holds 1.1 as float(1.1), not as the 1.1 that was typed
        local value = cond("`: type `id''" == "float", "float(`to')", "`to'")
        local wanted = strtrim(string(`value', "%20.17g"))
    }
    marksample touse, novarlist
    tempvar v
    quietly generate double `v' = .
    global TX_ARG : copy local wanted
    if "`vectors'" != "" {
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
        capture noisily _tx_core `id' `text' `v' if `touse', request(wmd) ///
            args(`"`path'"' `"`kept'"' `=("`measure'" == "rwmd")' `c(processors)')
    }
    else capture noisily _tx_core `id' `text' `v' if `touse', request(simto) args(`"`path'"' `scheme' `measure')
    local rc = _rc
    macro drop TX_ARG
    if `rc' exit `rc'
    local n = real("`r(N)'")
    if "`vectors'" != "" {
        display as text "terms with a vector: " as result r(N_vectors) as text " of " as result r(N_terms)
    }
    _tx_dropvar `generate'
    rename `v' `generate'
    label variable `generate' `"`measure' `=cond(`distance', "distance from", "similarity to")' `to'"'
    display as text "documents compared: " as result `n'
    return scalar N = `n'
end
