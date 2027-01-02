*! version 0.9.0
* The most central sentences of each document, by LexRank.
*   tx summarize [varname] [if] [in] [, sentences(#) frame(name) generate(name) threshold(#) damping(#) replace]
*   tx summarize [varname] [if] [in], keywords frame(name) [maxwords(#) mincount(#) language(name) replace]
program define tx_summarize, rclass
    version 17.0
    syntax [varlist(default=none max=1)] [if] [in] [, SENTences(integer -9) FRAME(name) GENerate(name) ///
        THREShold(real -9) DAMPing(real -9) KEYwords MAXWords(integer 2) MINCount(integer 2) LANGuage(string) REPLACE]
    local textvar `varlist'
    if "`keywords'" != "" {
        if `sentences' != -9 | `threshold' != -9 | `damping' != -9 {
            display as error "sentences(), threshold() and damping() do not go with keywords"
            exit 198
        }
        if "`frame'" == "" | "`generate'" != "" {
            display as error "keywords goes with frame(), not generate()"
            exit 198
        }
        if `maxwords' < 1 | `mincount' < 1 {
            display as error "maxwords() and mincount() must be at least 1"
            exit 198
        }
        if "`language'" == "" local language english
        local languages english german french spanish italian portuguese dutch swedish norwegian danish finnish russian
        if !`: list language in languages' {
            display as error "language() takes one of: `languages'"
            exit 198
        }
        _tx_frame `frame', `replace'
        _tx_data, text(`textvar')
        local text `r(text)'
        marksample touse, novarlist
        _tx_core `text' if `touse', request(keywords) args(`language' `maxwords' `mincount')
        local n = `r(N)'
        local found = `r(N_keywords)'
        tempname result
        _tx_table `result', columns(`r(columns)') widths(`r(widths)') rows(`found')
        capture frame drop `frame'
        frame rename `result' `frame'
        display as text "documents: " as result `n' as text "   keyword phrases: " as result `found'
        return scalar N = `n'
        return scalar N_keywords = `found'
        exit
    }
    if "`language'" != "" | `maxwords' != 2 | `mincount' != 2 {
        display as error "maxwords(), mincount() and language() go with keywords"
        exit 198
    }
    if `sentences' == -9 local sentences 3
    if `threshold' == -9 local threshold 0.1
    if `damping' == -9 local damping 0.85
    if `sentences' < 1 | `threshold' < 0 | `threshold' >= 1 | `damping' < 0 | `damping' >= 1 {
        display as error "sentences() must be positive, threshold() and damping() at least 0 and below 1"
        exit 198
    }
    if "`frame'`generate'" == "" {
        display as error "say where the sentences go: frame(), generate() or both"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_data, text(`textvar')
    local text `r(text)'
    local id `r(id)'
    if "`generate'" != "" {
        if "`replace'" == "" confirm new variable `generate'
        if inlist("`generate'", "`text'", "`id'") {
            display as error "`generate' is the text or identifier variable"
            exit 198
        }
    }
    marksample touse, novarlist
    local summary
    if "`generate'" != "" {
        tempvar summary
        quietly generate str2045 `summary' = ""
    }
    _tx_core `text' `id' `summary' if `touse', request(summarize) args("`threshold'" "`damping'" `sentences')
    local n = `r(N)'
    local found = `r(N_sentences)'
    local kept = `r(N_kept)'
    tempname result
    _tx_table `result', columns(`r(columns)') widths(`r(widths)') rows(`kept')
    if "`generate'" != "" {
        _tx_dropvar `generate'
        rename `summary' `generate'
        quietly compress `generate'
        label variable `generate' "summary of `text'"
    }
    if "`frame'" != "" {
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    display as text "documents: " as result `n' as text "   sentences: " as result `found' as text "   kept: " as result `kept'
    return scalar N = `n'
    return scalar N_sentences = `found'
    return scalar N_kept = `kept'
end

