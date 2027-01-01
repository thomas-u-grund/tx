*! version 0.9.0
* Sentiment of each document: VADER, or with lexicon() one's own word list with negators and intensifiers.
*   tx sentiment [textvar] [if] [in] [, generate(prefix) whole replace]
*   tx sentiment [textvar] [if] [in], lexicon(file) [shifters(file) before(5) after(2) amplifier(.8)
*       adversative(.25) frame(name) generate(prefix) replace]
program define tx_sentiment, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] [if] [in] [, GENerate(string) WHOLE REPLACE LEXicon(string) SHIFTers(string) BEFore(integer 5) AFTer(integer 2) ///
        AMPlifier(real .8) ADVersative(real .25) FRAME(name)]
    local own = `"`lexicon'"' != ""
    if !`own' & (`"`shifters'"' != "" | "`frame'" != "" | `before' != 5 | `after' != 2 | `amplifier' != .8 | `adversative' != .25) {
        display as error "shifters(), before(), after(), amplifier(), adversative() and frame() need lexicon()"
        exit 198
    }
    if `own' & ("`whole'" != "" | `before' < 0 | `after' < 0 | `amplifier' < 0 | `adversative' < 0) {
        display as error "whole belongs to the built-in method; before(), after(), amplifier() and adversative() must not be negative"
        exit 198
    }
    if `own' {
        confirm file `"`lexicon'"'
        local shifterfile -
        if `"`shifters'"' != "" {
            confirm file `"`shifters'"'
            local shifterfile : copy local shifters
        }
        if "`frame'" != "" _tx_frame `frame', `replace'
    }
    if "`generate'" == "" local generate sent_
    * no identifier is needed: scores go back to the observation they came from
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
    local stats compound pos neu neg
    if `own' local stats score
    foreach s of local stats {
        confirm name `generate'`s'
        if "`replace'" == "" confirm new variable `generate'`s'
        if "`generate'`s'" == "`text'" {
            display as error "generate() would overwrite the text variable"
            exit 198
        }
    }
    marksample touse, novarlist
    local temps
    foreach s of local stats {
        tempvar v_`s'
        quietly generate double `v_`s'' = .
        local temps `temps' `v_`s''
    }
    local all = "`whole'" != ""
    if `own' {
        _tx_core `text' `temps' if `touse', request(shifted) ///
            args(`"`lexicon'"' `"`shifterfile'"' `before' `after' "`amplifier'" "`adversative'")
        local n = `r(N)'
        local sentences = `r(N_sentences)'
        local columns `r(columns)'
        local widths `r(widths)'
        local rows = `r(rows)'
        if "`frame'" != "" {
            tempname result
            _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
            capture frame drop `frame'
            frame rename `result' `frame'
        }
    }
    else {
        _tx_core `text' `temps' if `touse', request(sentiment) args(`c(processors)' `all')
        local n = real("`r(N)'")
    }
    foreach s of local stats {
        _tx_dropvar `generate'`s'
        rename `v_`s'' `generate'`s'
    }
    display as text "documents: " as result `n' as text " (from `text')"
    foreach s of local stats {
        quietly summarize `generate'`s' if `touse'
        display as text "  mean `generate'`s'" _col(30) as result %8.4f r(mean)
        return scalar mean_`s' = r(mean)
    }
    return scalar N = `n'
    if `own' return scalar N_sentences = `sentences'
end
