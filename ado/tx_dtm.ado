*! version 0.9.0
program define tx_dtm, rclass
    version 17.0
    mata: st_local("cmdline", "tx dtm" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    syntax [varlist(default=none max=1)] [if] [in], name(string) [TOKens(string) MINTERMfreq(integer 1) MINDOCfreq(integer 1) ///
        MAXDOCprop(real 1) MAXTERMs(integer 0) HASH(integer 0) replace *]
    if `mintermfreq' < 1 | `mindocfreq' < 1 | `maxterms' < 0 | `hash' < 0 | `hash' > 16777216 | `maxdocprop' <= 0 | `maxdocprop' > 1 {
        display as error "trimming options out of range"
        exit 198
    }
    if "`tokens'" != "" & `"`options'"' != "" {
        display as error `"tokens() already fixes how the text was split; not allowed with it: `options'"'
        exit 198
    }
    _tx_options, `options'
    local words `"`r(words)'"'
    local full `"`r(full)'"'
    local resources `"`r(resources)'"'
    local source -
    if "`tokens'" != "" {
        _tx_object `tokens', kind(tokens)
        local source `"`r(path)'"'
        _tx_source `"`source'"'
        local text `r(text)'
        local id `r(id)'
        if "`varlist'" != "" & "`varlist'" != "`text'" {
            display as error "tokens `tokens' were made from `text', not from `varlist'"
            exit 198
        }
    }
    else {
        _tx_data, text(`varlist')
        local text `r(text)'
        local id `r(id)'
    }
    _tx_object `name', kind(dtm) new `replace'
    local path `"`r(path)'"'

    marksample touse, novarlist
    _tx_core `text' `id' if `touse', request(dtm) ///
        args(`c(processors)' `"`path'"' `"`source'"' `mintermfreq' `mindocfreq' "`maxdocprop'" `maxterms' `hash' `words' "textvar=`text'")
    local docs = real("`r(N_docs)'")
    local terms = real("`r(N_terms)'")
    local nonzero = real("`r(N_nonzero)'")
    local sparsity = cond(`docs' * `terms' > 0, 1 - `nonzero' / (`docs' * `terms'), .)

    * with tokens(), the text was split as when the tokens were made: take that record over
    local sources
    if "`tokens'" != "" {
        local sources `"`"`source'"'"'
        _tx_prov read `"`source'"'
        if "`r(found)'" == "1" {
            mata: st_local("full", st_global("r(effective)"))
            mata: st_local("resources", st_global("r(resources)"))
        }
        else {
            _tx_core, request(describe) args(`"`source'"')
            local full `"`r(options)'"'
            local resources not recorded when the tokens were made
        }
    }
    local full `"`full' mintermfreq=`mintermfreq' mindocfreq=`mindocfreq' maxdocprop=`maxdocprop' maxterms=`maxterms' hash=`hash'"'
    mata: st_global("TX_P_COMMAND", st_local("cmdline"))
    mata: st_global("TX_P_EFFECTIVE", st_local("full"))
    mata: st_global("TX_P_RESOURCES", st_local("resources"))
    _tx_prov write, object(`"`path'"') text(`text') id(`id') used(`touse') docs(`docs') sources(`sources')

    display as text "dtm " as result "`name'" as text ": " as result `docs' as text " documents, " ///
        as result `terms' as text " terms, " as result %5.1f 100 * `sparsity' as text "% empty cells (from `text')"
    return local textvar `text'
    return scalar N_docs = `docs'
    return scalar N_terms = `terms'
    return scalar N_nonzero = `nonzero'
    return scalar sparsity = `sparsity'
end
