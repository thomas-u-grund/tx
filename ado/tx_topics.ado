*! version 0.9.0
* Topics from the meaning of documents.
*   tx topics [textvar] [if] [in], generate(newvar) emb(name)|model(name|file) [options]
program define tx_topics, rclass
    version 17.0
    syntax [varlist(default=none max=1)] [if] [in], GENerate(name) [EMB(name) MODel(string) MAXLength(integer 0) ///
        TRUNCation(string) CPU ///
        K(integer 0) MINSize(integer 10) NEIghbors(integer 15) COMPonents(integer 5) SEED(integer 1) ///
        STABility(integer 0) STRength(name) FRAME(name) TOP(integer 10) FORCE REPLACE ///
        NUMbers(string) STOPwords(string asis) *]
    if ("`emb'" != "") == (`"`model'"' != "") {
        display as error "give either emb(), made by tx embed, or model()"
        exit 198
    }
    if "`truncation'" != "" & `"`model'"' == "" {
        display as error "truncation() goes with model(); with emb() the documents have been read already"
        exit 198
    }
    if !inlist("`truncation'", "", "error", "warn", "allow", "split") {
        display as error "truncation() takes error, warn, allow or split"
        exit 198
    }
    if `k' == 1 | `k' < 0 | `minsize' < 2 | `neighbors' < 2 | `components' < 1 | `seed' < 0 | `stability' < 0 | `top' < 1 {
        display as error "k() takes 2 or more; minsize() and neighbors() at least 2; components() and top() at least 1"
        exit 198
    }
    * words that describe topics: without stop words and numbers unless asked
    * the stop words of the language of the documents, english unless language() says otherwise
    if `"`stopwords'"' == "" {
        * in a program of its own: syntax here would empty if and in
        _tx_topics_language, `options'
        local stopwords `r(language)'
    }
    if "`numbers'" == "" local numbers drop
    _tx_options, numbers(`numbers') stopwords(`stopwords') `options'
    local words `"`r(words)'"'
    if "`replace'" == "" {
        confirm new variable `generate'
        if "`strength'" != "" confirm new variable `strength'
    }
    if "`generate'" == "`strength'" {
        display as error "generate() and strength() need different names"
        exit 198
    }
    _tx_frame `frame', `replace'

    if "`emb'" != "" {
        _tx_object `emb', kind(emb)
        local object `"`r(path)'"'
        _tx_source `"`object'"'
        if "`varlist'" != "" & "`varlist'" != "`r(text)'" {
            display as error "embeddings `emb' were made from `r(text)', not from `varlist'"
            exit 198
        }
    }
    else _tx_data, text(`varlist')
    local text `r(text)'
    local id `r(id)'
    foreach v in `generate' `strength' {
        if inlist("`v'", "`text'", "`id'") {
            display as error "`v' is the text or identifier variable"
            exit 198
        }
    }
    marksample touse, novarlist

    if `"`model'"' != "" {
        capture which tx_embed
        if _rc {
            display as error "model() needs the package txnn, which is not installed: type tx install"
            exit 199
        }
        _tx_object _tx_topics, kind(emb) new replace
        local object `"`r(path)'"'
        tx_embed `text' if `touse', model(`"`model'"') name(_tx_topics) replace maxlength(`maxlength') truncation(`truncation') `cpu'
    }

    tempvar t s
    quietly generate double `t' = .
    quietly generate double `s' = .
    local force = "`force'" != ""
    capture noisily _tx_core `text' `id' `t' `s' if `touse', request(topics) ///
        args(`"`object'"' `c(processors)' `k' `minsize' `neighbors' `components' `seed' `stability' `top' `force' `words')
    local rc = _rc
    if `"`model'"' != "" {
        capture erase `"`object'"'
        capture erase `"`object'.prov"'
    }
    if `rc' exit `rc'

    local n = real("`r(N)'")
    local topics = real("`r(N_topics)'")
    local none = real("`r(N_none)'")
    local stable = real("`r(stability)'")
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    forvalues j = 1/`topics' {
        local size`j' = real("`r(size_`j')'")
        local words`j' `"`r(words_`j')'"'
    }
    if "`frame'" != "" {
        tempname result
        _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
        capture frame drop `frame'
        frame rename `result' `frame'
    }

    _tx_dropvar `generate'
    rename `t' `generate'
    capture label drop `generate'
    forvalues j = 1/`topics' {
        label define `generate' `j' `"`j': `words`j''"', add
    }
    if `topics' label values `generate' `generate'
    quietly compress `generate'
    label variable `generate' "topic"
    if "`strength'" != "" {
        _tx_dropvar `strength'
        rename `s' `strength'
        label variable `strength' "cosine to the centre of the topic"
    }

    display as text "documents: " as result `n' as text "   topics: " as result `topics' ///
        as text "   in no topic: " as result `none' as text "   (from `text')"
    if `topics' {
        display as text _newline "  topic  documents  words"
        forvalues j = 1/`topics' {
            display as result %7.0f `j' %11.0f `size`j'' `"  `words`j''"'
        }
    }
    else display as text "no topics found; try a smaller minsize(), or set the number with k()"
    if `stability' > 0 display as text _newline "stability over " as result `stability' ///
        as text " further runs (1 = same grouping each time): " as result %5.3f `stable'
    return scalar N = `n'
    return scalar N_topics = `topics'
    return scalar N_none = `none'
    if `stability' > 0 return scalar stability = `stable'
end

program define _tx_topics_language, rclass
    version 17.0
    syntax [, LANGuage(string) *]
    return local language = cond("`language'" == "", "english", lower("`language'"))
end
