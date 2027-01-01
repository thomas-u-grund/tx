*! version 0.9.0
* Lists the stored objects of this session.
program define tx_dir, rclass
    version 17.0
    syntax
    local any 0
    foreach kind in tokens dtm emb stm clf {
        local names
        if `"$TX_DIR"' != "" {
            local files : dir `"$TX_DIR"' files "*.`kind'", respectcase
            foreach f of local files {
                local names `names' `=substr("`f'", 1, strlen("`f'") - strlen(".`kind'"))'
            }
        }
        local names : list sort names
        foreach name of local names {
            if !`any' display as text "name" _col(34) "kind" _col(43) "documents" _col(56) "types/terms/dim/topics"
            local any 1
            local what = cond("`kind'" == "stm", "model", cond("`kind'" == "clf", "classes", "describe"))
            _tx_core, request(`what') args(`"$TX_DIR/`name'.`kind'"')
            if "`kind'" == "stm" local size `r(k)'
            else if "`kind'" == "clf" local size `r(N_terms)'
            else local size = cond("`kind'" == "dtm", "`r(N_terms)'", cond("`kind'" == "emb", "`r(N_dim)'", "`r(N_types)'"))
            display as result "`name'" _col(34) "`kind'" _col(43) %9.0fc `=cond("`r(N_docs)'" == "", ".", "`r(N_docs)'")' _col(56) %11.0fc `size'
        }
        return local `kind' `names'
    }
    if !`any' display as text "no objects"
end
