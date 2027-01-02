*! version 0.9.0
* A dictionary learnt from an outcome: the words Stata's lasso keeps, with their coefficients as weights.
program define tx_dictlearn, rclass
    version 17.0
    syntax [varname(numeric default=none)] [if] [in], SAVing(string) [DTM(name) TOKens(name) SEEDWords(string) ///
        Window(integer 5) MINCount(integer 10) MINPairs(integer 3) TOP(integer 30) FRAME(name) ///
        CATegory(name) COUNTs SEED(integer 1) LOGit SELection(passthru) REPLACE]
    * from seed words: no outcome, the words that keep company with them
    if `"`seedwords'"' != "" {
        if "`varlist'`dtm'`category'`counts'`logit'`selection'" != "" | "`tokens'" == "" {
            display as error "seedwords() takes tokens() and no outcome, dtm() or lasso options"
            exit 198
        }
        if `window' < 1 | `mincount' < 1 | `minpairs' < 1 | `top' < 1 {
            display as error "window(), mincount(), minpairs() and top() must be 1 or more"
            exit 198
        }
        confirm file `"`seedwords'"'
        if "`replace'" == "" confirm new file `"`saving'"'
        if "`frame'" != "" _tx_frame `frame', `replace'
        _tx_object `tokens', kind(tokens)
        local path `"`r(path)'"'
        _tx_source `"`path'"'
        local text `r(text)'
        local id `r(id)'
        marksample touse, novarlist
        _tx_core `text' `id' if `touse', request(expand) ///
            args(`"`path'"' `"`seedwords'"' `window' `mincount' `minpairs' `top' `"`saving'"')
        local n = real("`r(N)'")
        local words = real("`r(N_words)'")
        local columns `r(columns)'
        local widths `r(widths)'
        local rows = `r(rows)'
        display as result `words' as text " words found near the seed words in " as result `n' as text " documents; " ///
            "saved with the seeds in " as result `"`saving'"'
        display as text "read the list before using it: " as result `"tx dict using `saving', generate(s_)"'
        if "`frame'" != "" {
            tempname result
            _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
            capture frame drop `frame'
            frame rename `result' `frame'
        }
        return scalar N = `n'
        return scalar N_words = `words'
        exit
    }
    if "`varlist'" == "" | "`dtm'" == "" | "`tokens'`frame'" != "" {
        display as error "give an outcome and dtm(), or tokens() and seedwords()"
        exit 198
    }
    local y `varlist'
    if "`category'" == "" local category `y'
    if "`replace'" == "" confirm new file `"`saving'"'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local id `r(id)'
    local text `r(text)'
    marksample touse
    * documents the matrix was not made from have no words to learn from
    tempvar in
    quietly generate byte `in' = 0
    _tx_core `text' `id' `in' if `touse', request(indtm) args(`"`path'"')
    quietly count if `touse' & !`in'
    if r(N) display as text "note: " as result r(N) as text " documents are not in `dtm' and are left out"
    quietly replace `touse' = 0 if !`in'
    quietly count if `touse'
    if !r(N) {
        display as error "no observations: no document with a value of `y' is in `dtm'"
        exit 2000
    }
    * how the words of the matrix were made: scoring has to do the same
    _tx_core, request(describe) args(`"`path'"')
    mata: _tx_scoring(st_global("r(options)"))
    if strpos(`"`scoring'"', "ngrams(") | strpos(`"`scoring'"', "characters(") {
        display as error "`dtm' counts runs of words or letters, and tx dict cannot score a text with them:"
        display as error "make the matrix without ngrams() and characters(); phrases() joins the phrases you need"
        exit 198
    }
    if "`logit'" != "" {
        capture assert inlist(`y', 0, 1) if `touse'
        if _rc {
            display as error "with logit, `y' must be 0 or 1"
            exit 450
        }
    }
    tempname long wide total
    quietly tx_export, dtm(`dtm') frame(`long')
    * shares are of all words of a document, as tx dict counts them, also of the words trimmed off the matrix
    if "`counts'" == "" {
        quietly count if `touse'
        if r(N) {
            quietly tx_dtm `text' if `touse', name(_tx_total) replace `scoring'
            quietly tx_export, dtm(_tx_total) frame(`total')
            _tx_object _tx_total, kind(dtm)
            erase `"`r(path)'"'
        }
    }
    frame put `id' `y' if `touse', into(`wide')
    local totals
    if "`counts'" == "" local totals `total'
    frame `wide': mata: _tx_widen("`long'", "`id'", "`totals'")
    if !`p' {
        display as error "no words to learn from: the documents used have no word of `dtm'"
        exit 2000
    }
    local kind = cond("`logit'" != "", "logit", "linear")
    frame `wide' {
        local chosen = cond("`selection'" == "", "selection(cv)", "`selection'")
        capture quietly lasso `kind' `y' txw1-txw`p', `chosen' rseed(`seed')
        * cross-validation finds no best penalty when the words separate the outcome ever better
        if _rc == 430 & "`selection'" == "" {
            display as text "(using selection(plugin) instead)"
            capture noisily quietly lasso `kind' `y' txw1-txw`p', selection(plugin) rseed(`seed')
        }
        // any other failure: run again so that lasso says why
        else if _rc quietly lasso `kind' `y' txw1-txw`p', `chosen' rseed(`seed')
        if _rc exit _rc
        local n = e(N)
        tempname b
        matrix `b' = e(b)
        mata: _tx_dictwrite("`b'", st_local("saving"), st_local("category"))
    }
    if !`kept' {
        erase `"`saving'"'
        display as error "lasso kept no word; nothing to save"
        exit 498
    }
    display as text "lasso `kind' on " as result `n' as text " documents and " as result `p' as text " words kept " ///
        as result `kept' as text " words"
    local share = cond("`counts'" == "", " proportion", "")
    local how
    if `"`scoring'"' != "" local how `" `scoring'"'
    local file `"`saving'"'
    if strpos(`"`saving'"', " ") local file `""`saving'""'
    local score `"tx dict `text' using `file', generate(s_)`share'`how'"'
    display as text "score new documents, made like `dtm', with"
    display as result `"    `score'"'
    display as text "and add the constant " as result %9.0g `constant' as text " to s_`category'"
    return local score `"`score'"'
    return scalar N = `n'
    return scalar N_words = `kept'
    return scalar constant = `constant'
end

version 17.0
mata:
// One variable per word, for the documents of the current frame; the words go to local words of the caller.
// The words with a coefficient, one per line; each variable's label holds its word.
void _tx_dictwrite(string scalar bname, string scalar path, string scalar category)
{
    real rowvector b
    string matrix names
    real scalar h, j, kept, constant

    b = st_matrix(bname)
    names = st_matrixcolstripe(bname)
    if (fileexists(path)) unlink(path)
    h = fopen(path, "w")
    kept = constant = 0
    for (j = 1; j <= cols(b); j++) {
        if (names[j, 2] == "_cons") constant = b[j]
        else if (b[j] != 0) {
            fput(h, category + char(9) + st_varlabel(names[j, 2]) + char(9) + strtrim(strofreal(b[j], "%21.0g")))
            kept++
        }
    }
    fclose(h)
    st_local("kept", strofreal(kept))
    st_local("constant", strofreal(constant, "%21.0g"))
}

// The options of tx dtm and tx dict that reproduce the words of an object, from the options it records.
void _tx_scoring(string scalar recorded)
{
    string rowvector parts
    string colvector key, value
    string scalar out, v
    real scalar i

    parts = tokens(recorded)
    key = value = J(0, 1, "")
    for (i = 1; i <= cols(parts); i++) {
        if (ustrregexm(parts[i], "^(lower|punct|numbers|urls|hyphens|stem|stopwords|ngrams|lemma|language|skip|characters|minlength|maxlength|keep|drop|phrases|substitute|textvar)=(.*)$")) {
            key = key \ ustrregexs(1)
            value = value \ ustrregexs(2)
        }
        else if (rows(value)) value[rows(value)] = value[rows(value)] + " " + parts[i]  // a path with a space
    }
    out = ""
    for (i = 1; i <= rows(key); i++) {
        v = value[i]
        if (key[i] == "lower" & v == "0") out = out + " nolower"
        else if (key[i] == "punct" & v == "1") out = out + " punct"
        else if (key[i] == "numbers" & v == "0") out = out + " numbers(drop)"
        else if (key[i] == "urls" & v == "0") out = out + " urls(drop)"
        else if (key[i] == "hyphens" & v == "0") out = out + " hyphens(split)"
        else if ((key[i] == "stem" | key[i] == "lemma") & v == "1") out = out + " " + key[i]
        else if (key[i] == "stopwords" & v != "none") out = out + " stopwords(" + (strpos(v, " ") ? char(34) + v + char(34) : v) + ")"
        else if (key[i] == "ngrams" & v != "1") out = out + " ngrams(" + subinstr(v, ",", " ") + ")"
        else if (anyof(("skip", "keep", "drop"), key[i])) out = out + " " + key[i] + "(" + subinstr(v, ",", " ") + ")"
        else if (anyof(("phrases", "substitute"), key[i])) out = out + " " + key[i] + "(" + char(34) + v + char(34) + ")"
        else if (anyof(("language", "characters", "minlength", "maxlength"), key[i])) out = out + " " + key[i] + "(" + v + ")"
    }
    st_local("scoring", strtrim(out))
}

void _tx_widen(string scalar long_, string scalar idname, string scalar totals)
{
    string scalar here, name
    string colvector id, doc, term, words
    real colvector count, total, allcount
    string colvector alldoc
    real scalar shares
    real matrix X
    transmorphic rows_, cols_
    real scalar i, r, c, p

    if (st_isstrvar(idname)) id = st_sdata(., idname)
    else id = strofreal(st_data(., idname), "%18.0g")
    here = st_framecurrent()
    st_framecurrent(long_)
    // no word in any document used (on no observations st_data() gives a 0 x 0 matrix)
    if (!st_nobs()) {
        st_framecurrent(here)
        st_local("p", "0")
        return
    }
    doc = st_isstrvar("docid") ? st_sdata(., "docid") : strofreal(st_data(., "docid"), "%18.0g")
    term = st_sdata(., "term")
    count = st_data(., "count")
    st_framecurrent(here)
    rows_ = asarray_create()
    for (i = 1; i <= rows(id); i++) asarray(rows_, id[i], i)
    cols_ = asarray_create()
    words = J(0, 1, "")
    total = J(rows(id), 1, 0)
    shares = totals != ""
    if (shares) {
        st_framecurrent(totals)
        alldoc = st_isstrvar("docid") ? st_sdata(., "docid") : strofreal(st_data(., "docid"), "%18.0g")
        allcount = st_data(., "count")
        st_framecurrent(here)
        for (i = 1; i <= rows(alldoc); i++) {
            if (asarray_contains(rows_, alldoc[i])) total[asarray(rows_, alldoc[i])] = total[asarray(rows_, alldoc[i])] + allcount[i]
        }
    }
    for (i = 1; i <= rows(doc); i++) {
        if (!asarray_contains(rows_, doc[i])) continue
        if (!asarray_contains(cols_, term[i])) {
            words = words \ term[i]
            asarray(cols_, term[i], rows(words))
        }
    }
    p = rows(words)
    if (p > st_numscalar("c(maxvar)") - st_nvar() - 10) {
        errprintf("%g words are more variables than Stata allows here; trim the dtm (mindocfreq(), maxterms())\n", p)
        exit(900)
    }
    X = J(rows(id), p, 0)
    for (i = 1; i <= rows(doc); i++) {
        if (!asarray_contains(rows_, doc[i])) continue
        r = asarray(rows_, doc[i])
        c = asarray(cols_, term[i])
        X[r, c] = shares ? count[i] / total[r] : count[i]
    }
    list = ""
    for (c = 1; c <= p; c++) {
        name = "txw" + strofreal(c)
        st_store(., st_addvar("double", name), X[, c])
        st_varlabel(name, words[c])
    }
    st_local("p", strofreal(p))
}
end
