*! version 0.9.0
* Counts the words of dictionary categories in each document.
*   tx dict [textvar] using file [if] [in], generate(prefix) [tokens(name) proportion levels(#) replace token_options]
program define tx_dict, rclass
    version 17.0
    syntax [varlist(default=none max=1)] using/ [if] [in], GENerate(string) [TOKens(name) PROPortion LEVels(integer 0) REPLACE *]
    if `levels' < 0 {
        display as error "levels() must not be negative"
        exit 198
    }
    confirm file `"`using'"'
    if "`tokens'" != "" & `"`options'"' != "" {
        display as error `"tokens() already fixes how the text was split; not allowed with it: `options'"'
        exit 198
    }
    if "`tokens'" == "" {
        _tx_options, `options'
        local words `"`r(words)'"'
        _tx_data, text(`varlist')
    }
    else {
        _tx_object `tokens', kind(tokens)
        local path `"`r(path)'"'
        _tx_source `"`path'"'
        if "`varlist'" != "" & "`varlist'" != "`r(text)'" {
            display as error "tokens `tokens' were made from `r(text)', not from `varlist'"
            exit 198
        }
    }
    local text `r(text)'
    local id `r(id)'

    _tx_core, request(categories) args(`"`using'"' `levels')
    local categories `r(categories)'
    local news
    foreach c of local categories {
        local v `generate'`c'
        confirm name `v'
        if "`replace'" == "" confirm new variable `v'
        if inlist("`v'", "`text'", "`id'") {
            display as error "generate() would overwrite the text or identifier variable"
            exit 198
        }
        local news `news' `v'
    }

    marksample touse, novarlist
    if "`tokens'" == "" {
        tempfile path
        _tx_core `text' `id' if `touse', request(token) args(`c(processors)' `"`path'"' `words' "textvar=`text'")
    }
    local temps
    local i 0
    foreach c of local categories {
        local ++i
        tempvar v`i'
        quietly generate double `v`i'' = .
        local temps `temps' `v`i''
    }
    local prop = "`proportion'" != ""
    _tx_core `text' `id' `temps' if `touse', request(dict) args(`"`path'"' `"`using'"' `prop' `levels')
    local n = real("`r(N)'")
    local nomatch = real("`r(N_nomatch)'")

    local i 0
    foreach v of local news {
        local ++i
        _tx_dropvar `v'
        rename `v`i'' `v'
        quietly compress `v'
        label variable `v' `"dictionary: `: word `i' of `categories''"'
    }
    display as text "documents: " as result `n' as text " (from `text')"
    foreach v of local news {
        quietly summarize `v' if `touse'
        display as text "  mean `v'" _col(34) as result %9.4f r(mean)
    }
    return scalar N = `n'
    return scalar N_nomatch = `nomatch'
    return local variables `news'
end
