*! version 0.9.0
*   tx describe name
* A stored object: its size, and the record of how it was made.
program define tx_describe, rclass
    version 17.0
    syntax name(name=object)
    local found 0
    foreach kind in tokens dtm emb stm clf {
        capture confirm file `"$TX_DIR/`object'.`kind'"'
        if _rc | `"$TX_DIR"' == "" continue
        local path `"$TX_DIR/`object'.`kind'"'
        if `found' {
            * one name may stand for several kinds; all are shown, r() holds the first
            display ""
        }
        local request = cond("`kind'" == "stm", "model", cond("`kind'" == "clf", "classes", "describe"))
        _tx_core, request(`request') args(`"`path'"')
        foreach r in N_docs N_terms N_nonzero N_tokens N_types N_dim N_classes k method options {
            local `r' `"`r(`r')'"'
        }
        _tx_prov read `"`path'"'
        local recorded `r(found)'
        local keys command effective resources signature n_data n_docs n_excluded n_missing n_empty n_truncated ///
            seed model model_checksum tx_version platform stata_version os date
        foreach key of local keys {
            mata: st_local("p_`key'", st_global("r(`key')"))
        }
        local n_sources 0
        forvalues j = 1/20 {
            mata: st_local("source`j'", st_global("r(source`j')"))
            if `"`source`j''"' == "" continue, break
            local n_sources `j'
        }
        if "`N_docs'" == "" local N_docs `p_n_docs'

        display as text "`kind' " as result "`object'"
        if "`N_docs'" != "" display as text "  documents: " as result `N_docs'
        if "`kind'" == "dtm" {
            display as text "  terms:     " as result `N_terms' as text "   non-empty cells: " as result `N_nonzero'
        }
        else if "`kind'" == "emb" {
            display as text "  dimensions: " as result `N_dim'
        }
        else if "`kind'" == "tokens" {
            display as text "  tokens:    " as result `N_tokens' as text "   types: " as result `N_types'
        }
        else if "`kind'" == "stm" {
            display as text "  topics:    " as result `k'
        }
        else {
            display as text "  classes:   " as result `N_classes' as text "   words: " as result `N_terms' as text "   method: " as result "`method'"
        }
        if `"`options'"' != "" & !`recorded' display as text "  options:   " as result `"`options'"'
        if `recorded' {
            display as text "  command:   " as result `"`macval(p_command)'"'
            display as text "  effective: " as result `"`macval(p_effective)'"'
            forvalues j = 1/`n_sources' {
                display as text "  made from: " as result `"`macval(source`j')'"'
            }
            if "`p_signature'" != "" display as text "  signature of the documents: " as result "`p_signature'"
            if "`p_n_data'" != "" display as text "  observations: " as result `p_n_data' as text "   left out (if, in, no words): " as result `p_n_excluded' ///
                as text "   for missing values: " as result `p_n_missing' as text "   empty texts kept: " as result `p_n_empty' ///
                as text "   cut short: " as result `p_n_truncated'
            if `"`macval(p_model)'"' != "" display as text "  model:     " as result `"`macval(p_model)'"' as text "  " as result "`p_model_checksum'"
            if `"`macval(p_resources)'"' != "" display as text "  resources: " as result `"`macval(p_resources)'"'
            display as text "  seed:      " as result "`p_seed'"
            display as text "  made:      " as result "`p_date'" as text " by tx " as result "`p_tx_version'" ///
                as text " (`p_platform', Stata `p_stata_version', `p_os')"
        }
        else display as text "  no record of how it was made (it comes from an earlier version of tx)"

        if !`found' {
            return clear
            return local kind `kind'
            return local options `"`options'"'
            if "`N_docs'" != "" return scalar N_docs = `N_docs'
            if "`kind'" == "dtm" {
                return scalar N_terms = `N_terms'
                return scalar N_nonzero = `N_nonzero'
            }
            else if "`kind'" == "emb" {
                return scalar N_dim = `N_dim'
            }
            else if "`kind'" == "tokens" {
                return scalar N_tokens = `N_tokens'
                return scalar N_types = `N_types'
            }
            else if "`kind'" == "stm" {
                return scalar k = `k'
            }
            else {
                return scalar N_classes = `N_classes'
                return scalar N_terms = `N_terms'
                return local method `method'
            }
            if `recorded' {
                return local cmdline : copy local p_command
                return local effective : copy local p_effective
                return local resources : copy local p_resources
                return local signature `p_signature'
                return local seed `p_seed'
                return local model : copy local p_model
                return local model_checksum `p_model_checksum'
                return local tx_version `p_tx_version'
                return local platform `p_platform'
                return local stata_version `p_stata_version'
                return local os `"`p_os'"'
                return local date `"`p_date'"'
                forvalues j = 1/`n_sources' {
                    return local source`j' : copy local source`j'
                }
                foreach key in data excluded missing empty truncated {
                    if "`p_n_`key''" != "" return scalar N_`key' = `p_n_`key''
                }
            }
        }
        local found 1
    }
    if !`found' {
        display as error "object `object' not found"
        exit 111
    }
end
