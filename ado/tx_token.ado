*! version 0.9.0
program define tx_token, rclass
    version 17.0
    mata: st_local("cmdline", "tx token" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    syntax [varlist(default=none max=1)] [if] [in], name(string) [replace *]
    _tx_options, `options'
    local words `"`r(words)'"'
    local shown `"`r(text)'"'
    local full `"`r(full)'"'
    local resources `"`r(resources)'"'
    _tx_data, text(`varlist')
    local text `r(text)'
    local id `r(id)'
    _tx_object `name', kind(tokens) new `replace'
    local path `"`r(path)'"'

    marksample touse, novarlist
    _tx_core `text' `id' if `touse', request(token) args(`c(processors)' `"`path'"' `words' "textvar=`text'")
    local docs = real("`r(N_docs)'")
    local tokens = real("`r(N_tokens)'")
    local types = real("`r(N_types)'")

    mata: st_global("TX_P_COMMAND", st_local("cmdline"))
    mata: st_global("TX_P_EFFECTIVE", st_local("full"))
    mata: st_global("TX_P_RESOURCES", st_local("resources"))
    _tx_prov write, object(`"`path'"') text(`text') id(`id') used(`touse') docs(`docs')

    display as text "tokens " as result "`name'" as text ": " as result `docs' as text " documents, " ///
        as result `tokens' as text " tokens, " as result `types' as text " types (from `text')"
    return scalar N_docs = `docs'
    return scalar N_tokens = `tokens'
    return scalar N_types = `types'
    return local textvar `text'
    return local options `"`shown'"'
end
