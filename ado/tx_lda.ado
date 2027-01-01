*! version 0.9.0
* Latent Dirichlet allocation.
program define tx_lda, rclass
    version 17.0
    mata: st_local("cmdline", "tx lda" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    syntax [if] [in], DTM(name) [K(integer 0) PREValence(string) SEEDS(string) *]
    if `"`prevalence'"' != "" & `"`seeds'"' == "" {
        display as error "prevalence() goes with seeds(); for topics without keywords, use tx stm"
        exit 198
    }
    if `"`prevalence'"' != "" local options `options' prevalence(`prevalence')
    if `"`seeds'"' != "" local options `"`options' seeds(`"`seeds'"')"'
    mata: st_global("TX_P_TYPED", st_local("cmdline"))
    _tx_stm lda `if' `in', dtm(`dtm') k(`k') `options'
    return add
end
