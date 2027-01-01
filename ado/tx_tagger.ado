*! version 0.9.0
* A tagger learnt from hand-tagged text:  tx tagger train using data, saving(file)
*                                          tx tagger test using data, tagger(file)
program define tx_tagger, rclass
    version 17.0
    gettoken what 0 : 0, parse(" ,")
    if !inlist("`what'", "train", "test") {
        display as error "tx tagger train using ... or tx tagger test using ..."
        exit 198
    }
    syntax using/ [, SAVing(string) TAGger(string) WORDColumn(integer 2) TAGColumn(integer 4) MAXITer(integer -999) ///
        SEED(integer 1) REPLACE]
    confirm file `"`using'"'
    if `maxiter' == -999 local maxiter 8
    if `wordcolumn' < 1 | `tagcolumn' < 1 | `maxiter' < 1 | `maxiter' > 100 {
        display as error "wordcolumn() and tagcolumn() count from 1; maxiter() is 1 to 100"
        exit 198
    }
    if "`what'" == "train" {
        if `"`saving'"' == "" | `"`tagger'"' != "" {
            display as error "tx tagger train needs saving()"
            exit 198
        }
        if "`replace'" == "" confirm new file `"`saving'"'
        local model `"`saving'"'
    }
    else {
        if `"`tagger'"' == "" | `"`saving'"' != "" {
            display as error "tx tagger test needs tagger()"
            exit 198
        }
        confirm file `"`tagger'"'
        local model `"`tagger'"'
    }
    _tx_core, request(tagger) args(`what' `"`using'"' `"`model'"' `wordcolumn' `tagcolumn' `maxiter' `seed')
    local s `r(N_sentences)'
    local w `r(N_words)'
    local k `r(N_tags)'
    local a `r(accuracy)'
    display as text "sentences: " as result `s' as text "   words: " as result `w' as text "   tags: " as result `k'
    display as text "share of words tagged right: " as result %6.4f `a' ///
        as text cond("`what'" == "train", " (on the text learnt from; test on other text)", "")
    return scalar N_sentences = `s'
    return scalar N_words = `w'
    return scalar N_tags = `k'
    return scalar accuracy = `a'
end
