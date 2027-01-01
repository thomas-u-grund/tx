*! version 0.9.0
program define tx_stats, rclass
    version 17.0
    syntax [varlist(default=none max=1)] [if] [in] [, TOKens(name) WORDs SENTences SYLlables FLEsch FK TTR MATtr(integer 0) ///
        FOG SMOG ARI COLEman LIX RIX FORcast CTTR HERdan GUIraud MAAS YULEk SIMpson HAPax ENTropy MTLD HDD ///
        MSTTR(integer 0) MEASures(string) FAMiliar(string) ///
        GENerate(string) REPLACE]
    local stats
    foreach s in words sentences syllables flesch fk ttr fog smog ari coleman lix rix forcast cttr herdan ///
        guiraud maas yulek simpson hapax entropy mtld hdd {
        local full : word 1 of ``s''
        if "`full'" != "" local stats `stats' `s'
    }
    local window 50
    if `mattr' != 0 {
        if `mattr' < 1 {
            display as error "mattr() takes a window of at least 1 word"
            exit 198
        }
        local window `mattr'
        local stats `stats' mattr
    }
    local others coleman1 coleman2 clecp clgrade dbryan1 dbryan2 dickes elf farr fleschpsk fogpsk fognri forcastrgl ///
        fucks linsear nws nws2 nws3 nws4 smogc smogsimple smogde strain wheeler sentencelength wordlength wordsyllables ///
        uber summer yulei vm
    local listed dalechall dalechallold dalechallpsk spache spacheold
    local measures = lower(`"`measures'"')
    foreach s of local measures {
        if !`: list s in others' & !`: list s in listed' {
            display as error "measures(): `s' is not one of `others' `listed'"
            exit 198
        }
        if `: list s in listed' & `"`familiar'"' == "" {
            display as error "`s' needs familiar(), a file with the words taken as known"
            exit 198
        }
    }
    if `"`familiar'"' != "" confirm file `"`familiar'"'
    if `msttr' != 0 {
        if `msttr' < 1 | `mattr' != 0 & `mattr' != `msttr' {
            display as error "msttr() takes a segment of at least 1 word, the same as mattr() if both are asked"
            exit 198
        }
        local window `msttr'
        local stats `stats' msttr
    }
    local measures : list uniq measures
    local stats `stats' `measures'
    if "`stats'" == "" local stats words sentences flesch
    if "`generate'" == "" local generate tx_

    foreach s of local stats {
        confirm name `generate'`s'
        if "`replace'" == "" confirm new variable `generate'`s'
    }
    if "`tokens'" == "" {
        _tx_data, text(`varlist')
    }
    else {
        _tx_object `tokens', kind(tokens)
        _tx_source `"`r(path)'"'
        if "`varlist'" != "" & "`varlist'" != "`r(text)'" {
            display as error "tokens `tokens' were made from `r(text)', not from `varlist'"
            exit 198
        }
    }
    local text `r(text)'
    local id `r(id)'
    foreach s of local stats {
        if inlist("`generate'`s'", "`text'", "`id'") {
            display as error "generate() would overwrite the text or identifier variable"
            exit 198
        }
    }

    local source -
    if "`tokens'" != "" {
        _tx_object `tokens', kind(tokens)
        local source `"`r(path)'"'
        _tx_core, request(describe) args(`"`source'"')
        local o " `r(options)' "
        foreach changed in skip characters minlength maxlength keep drop phrases substitute {
            if strpos(`"`o'"', " `changed'=") {
                display as error "tx stats needs tokens made without `changed'()"
                exit 198
            }
        }
        if strpos(`"`o'"', " lemma=1 ") {
            display as error "tx stats needs tokens made without lemma"
            exit 198
        }
        foreach need in punct=0 stem=0 stopwords=none ngrams=1 {
            if !strpos(`"`o'"', " `need' ") {
                display as error "tx stats needs tokens made without punct, stem, stopwords() and ngrams()"
                exit 198
            }
        }
    }

    marksample touse, novarlist
    local temps
    foreach s of local stats {
        tempvar v_`s'
        quietly generate double `v_`s'' = .
        local temps `temps' `v_`s''
    }
    global TX_FAMILIAR : copy local familiar
    local asked : subinstr local stats " " ",", all
    capture noisily _tx_core `text' `id' `temps' if `touse', request(stats) ///
        args(`c(processors)' `window' `"`source'"' `"`asked'"')
    local failed = _rc
    macro drop TX_FAMILIAR
    if `failed' exit `failed'
    local n = real("`r(N)'")
    local nonlatin = real("`r(N_nonlatin)'")
    foreach s of local stats {
        local mean_`s' = real("`r(mean_`s')'")
    }

    foreach s of local stats {
        _tx_dropvar `generate'`s'
        rename `v_`s'' `generate'`s'
        quietly compress `generate'`s'
    }
    display as text "documents: " as result `n' as text " (from `text')"
    * the lengths and the measures of vocabulary do not depend on the script
    local free words sentences ttr mattr cttr herdan guiraud maas yulek simpson hapax entropy mtld hdd msttr uber summer yulei vm
    local english : list stats - free
    if `nonlatin' & "`english'" != "" {
        display as text "note: " as result `nonlatin' as text " documents are mostly not in Latin letters; syllables and " ///
            "readability (made for English) are missing for them"
    }
    return scalar N_nonlatin = `nonlatin'
    foreach s of local stats {
        display as text "  mean `generate'`s'" _col(28) as result %9.2f `mean_`s''
        return scalar mean_`s' = `mean_`s''
    }
    return scalar N = `n'
end
