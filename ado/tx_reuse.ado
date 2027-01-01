*! version 0.9.0
* Passages that documents share.
*   tx reuse [if] [in], tokens(name) frame(name) [ngram(5) minimum(8) passages(20) common(100) replace]
program define tx_reuse, rclass
    version 17.0
    syntax [if] [in], TOKens(name) FRAME(name) [NGRAM(integer 5) MINimum(integer 8) PASSages(integer -999) ///
        COMmon(integer -999) MATCH(string) MISmatch(string) GAP(string) REPLACE FREQuent(integer 0) noTEXT POSitions]
    if `frequent' & "`passages'`common'`match'`mismatch'`gap'" != "-999-999" {
        display as error "frequent() compares no pairs: passages(), common(), match(), mismatch() and gap() do not apply"
        exit 198
    }
    if `passages' == -999 local passages 20
    if `common' == -999 local common 100
    foreach o in match mismatch gap {
        if "``o''" != "" confirm number ``o''
    }
    if "`match'" == "" local match 2
    if "`mismatch'" == "" local mismatch -1
    if "`gap'" == "" local gap -1
    if `ngram' < 1 | `minimum' < 1 | `passages' < 1 | `common' < 2 | `match' <= 0 | `mismatch' > 0 | `gap' >= 0 {
        display as error "ngram(), minimum() and passages() must be positive, common() at least 2, match() above 0, mismatch() at most 0, gap() below 0"
        exit 198
    }
    if `frequent' < 0 | `frequent' == 1 {
        display as error "frequent() is a number of documents, at least 2"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local textvar `r(text)'
    local id `r(id)'
    marksample touse, novarlist
    capture noisily _tx_core `textvar' `id' if `touse', request(reuse) ///
        args(`"`path'"' `ngram' `minimum' `passages' `common' "`match'" "`mismatch'" "`gap'" ///
        `c(processors)' `frequent' `=("`text'" == "")' `=("`positions'" != "")')
    local failed = _rc
    if `failed' == 198 display as error "tx: the plugin is older than these files; restart Stata, and type tx install if that does not help"
    if `failed' exit `failed'
    local n = `r(N)'
    local found = `r(N_passages)'
    if `frequent' local listed = `r(N_rows)'
    else local pairs = `r(N_pairs)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    capture frame drop `frame'
    frame rename `result' `frame'
    return scalar N = `n'
    return scalar N_passages = `found'
    if `frequent' {
        display as text "documents: " as result `n' as text "   passages in at least `frequent' documents: " as result `found' ///
            as text "   rows: " as result `listed' as text "   (frame " as result "`frame'" as text ")"
        return scalar N_rows = `listed'
        exit
    }
    display as text "documents: " as result `n' as text "   shared passages: " as result `found' ///
        as text "   in pairs: " as result `pairs' as text "   (frame " as result "`frame'" as text ")"
    return scalar N_pairs = `pairs'
end
