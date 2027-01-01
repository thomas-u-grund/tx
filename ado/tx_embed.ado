*! version 0.9.0
* One vector per document from an encoder model.
*   tx embed [textvar] [if] [in], model(name|file) [name(object) generate(prefix) maxlength(#) truncation(error|warn|allow|split) cpu replace]
program define tx_embed, rclass
    version 17.0
    mata: st_local("cmdline", "tx embed" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    syntax [varlist(default=none max=1)] [if] [in], MODel(string) [NAME(name) GENerate(name) ///
        MAXLength(integer 0) TRUNCation(string) CPU REPLACE]
    if "`truncation'" == "" local truncation warn
    if !inlist("`truncation'", "error", "warn", "allow", "split") {
        display as error "truncation() takes error, warn, allow or split"
        exit 198
    }
    if "`name'`generate'" == "" {
        display as error "give name() to keep the vectors, generate() to add them as variables, or both"
        exit 198
    }
    _tx_model, model(`"`model'"')
    local path `"`r(path)'"'
    local label `r(name)'
    _tx_data, text(`varlist')
    local text `r(text)'
    local id `r(id)'

    _tx_nn, request(info) args(`"`path'"')
    local dim = real("`r(n_embd)'")
    local limit = real("`r(max_length)'")
    local news
    if "`generate'" != "" {
        forvalues k = 1/`dim' {
            if "`replace'" == "" confirm new variable `generate'`k'
            else confirm name `generate'`k'
            if inlist("`generate'`k'", "`text'", "`id'") {
                display as error "generate() would overwrite the text or identifier variable"
                exit 198
            }
            local news `news' `generate'`k'
        }
    }
    if "`name'" != "" {
        _tx_object `name', kind(emb) new `replace'
        local object `"`r(path)'"'
    }
    * the vectors go to a temporary file first: with truncation(error) nothing may be saved
    tempfile vectors

    marksample touse, novarlist
    local gpu = "`cpu'" == ""
    _tx_nn `text' `id' if `touse', request(embed) ///
        args(`"`path'"' `"`vectors'"' `gpu' `c(processors)' `maxlength' `= "`truncation'" == "split"' "model=`label'" "textvar=`text'")
    local n = real("`r(N_docs)'")
    local cut = real("`r(N_truncated)'")
    local divided = real("`r(N_split)'")
    if `cut' > 0 & "`truncation'" == "error" {
        display as error "`cut' of `n' documents are longer than the model reads; nothing was saved (truncation(error))"
        display as error "Use truncation(split) to read them whole in pieces, or truncation(warn) or truncation(allow) to keep only their beginning"
        exit 498
    }
    if "`name'" != "" {
        quietly copy `"`vectors'"' `"`object'"', replace
        local full model=`label' maxlength=`maxlength' model_limit=`limit' truncation=`truncation' cpu=`=("`cpu'" != "")' threads=`c(processors)'
        local resources
    mata: st_global("TX_P_COMMAND", st_local("cmdline"))
    mata: st_global("TX_P_EFFECTIVE", st_local("full"))
    mata: st_global("TX_P_RESOURCES", st_local("resources"))
        _tx_prov write, object(`"`object'"') text(`text') id(`id') used(`touse') docs(`n') truncated(`cut') modelfile(`"`path'"')
    }

    if "`generate'" != "" {
        local temps
        forvalues k = 1/`dim' {
            tempvar v`k'
            quietly generate float `v`k'' = .
            local temps `temps' `v`k''
        }
        _tx_core `text' `id' `temps' if `touse', request(embvars) args(`"`vectors'"')
        forvalues k = 1/`dim' {
            _tx_dropvar `generate'`k'
            rename `v`k'' `generate'`k'
        }
    }
    display as text "documents: " as result `n' as text "   dimensions: " as result `dim' as text "   (from `text')"
    if `cut' > 0 & "`truncation'" == "warn" {
        display as error "warning: `cut' of `n' documents were longer than the model reads and were cut:"
        display as error "only their beginning was used; truncation(split) reads them whole"
    }
    if `divided' display as text "read in pieces and averaged: " as result `divided' as text " documents"
    return scalar N = `n'
    return scalar N_dim = `dim'
    return scalar N_truncated = `cut'
    return scalar N_split = `divided'
end
