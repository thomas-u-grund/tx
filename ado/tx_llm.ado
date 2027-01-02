*! version 0.9.0
* Codes documents with a language model.
*   tx llm code [textvar] [if] [in], provider(name) model(id) codebook(file) categories(words) generate(var) [options]
program define tx_llm, rclass
    version 17.0
    gettoken sub 0 : 0, parse(" ,")
    if !inlist("`sub'", "code", "extract") {
        display as error "tx llm takes code or extract; see {help tx llm}"
        exit 198
    }
    if "`sub'" == "extract" {
        _tx_llm_extract `macval(0)'
        return add
        exit
    }
    syntax [varlist(default=none max=1 string)] [if] [in], PROVider(string) MODel(string) CODEbook(string) ///
        CATegories(string) [GENerate(name) DRYrun CACHE(string) KEYFile(string) KEYEnv(string) BASEurl(string) ///
        EFFort(string) MAXTokens(integer 0) PARallel(integer 4) RETries(integer 5) TIMEout(integer 600) ///
        noFALLback REPLACE CONTEXTlength(integer 0)]
    if !inlist("`provider'", "anthropic", "openai", "ollama", "huggingface") {
        display as error "provider() takes anthropic, openai, ollama or huggingface"
        exit 198
    }
    * options that the provider would not see
    if "`provider'" == "ollama" & `"`effort'"' != "" {
        display as error "effort() is not used with provider(ollama)"
        exit 198
    }
    if "`provider'" != "ollama" & `contextlength' {
        display as error "contextlength() goes with provider(ollama)"
        exit 198
    }
    if "`provider'" != "anthropic" & "`fallback'" == "nofallback" {
        display as error "nofallback goes with provider(anthropic)"
        exit 198
    }
    mata: st_local("bad", strofreal(strpos(st_local("categories"), char(96)) | strpos(st_local("categories"), char(36))))
    if `bad' {
        display as error "category names may contain only letters, digits, _ and -"
        exit 198
    }
    local k : word count `categories'
    local unique : list uniq categories
    if `k' < 2 | `: word count `unique'' != `k' {
        display as error "categories() needs at least two different words"
        exit 198
    }
    foreach c of local categories {
        if !ustrregexm(`"`c'"', "^[\p{L}\p{N}_-]+$") {
            display as error "category names may contain only letters, digits, _ and -"
            exit 198
        }
    }
    confirm file `"`codebook'"'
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
    local dry = "`dryrun'" != ""
    if !`dry' & "`generate'" == "" {
        display as error "generate() is required"
        exit 198
    }
    if "`generate'" != "" {
        if "`replace'" == "" confirm new variable `generate'
        if "`generate'" == "`text'" {
            display as error "generate() would overwrite the text variable"
            exit 198
        }
        if "`generate'" == "`: char _dta[tx_id]'" {
            display as error "generate() would overwrite the variable that identifies the documents"
            exit 198
        }
    }

    marksample touse, novarlist
    tempvar v
    quietly generate double `v' = .
    foreach g in PROVIDER MODEL CODEBOOK CATEGORIES CACHE KEYFILE KEYENV BASE EFFORT MAXTOKENS NOFALLBACK FIELDS MANY OUT {
        global TX_LLM_`g'
    }
    global TX_LLM_PROVIDER `provider'
    global TX_LLM_MODEL : copy local model
    global TX_LLM_CODEBOOK : copy local codebook
    global TX_LLM_CATEGORIES : copy local categories
    global TX_LLM_CACHE : copy local cache
    global TX_LLM_KEYFILE : copy local keyfile
    global TX_LLM_KEYENV : copy local keyenv
    global TX_LLM_BASE : copy local baseurl
    global TX_LLM_EFFORT : copy local effort
    global TX_LLM_MAXTOKENS `maxtokens'
    global TX_LLM_NOFALLBACK = "`fallback'" == "nofallback"

    capture noisily _tx_llm `text' `v' if `touse', request(code) args(`dry' `parallel' `retries' `timeout' `contextlength')
    local rc = _rc
    foreach g in PROVIDER MODEL CODEBOOK CATEGORIES CACHE KEYFILE KEYENV BASE EFFORT MAXTOKENS NOFALLBACK FIELDS MANY OUT {
        macro drop TX_LLM_`g'
    }
    if `rc' {
        if `rc' == 1 display as text "stopped; answers received so far are in the cache file, if you gave one"
        exit `rc'
    }
    foreach s in N_coded N_cached N_to_send N_empty N_refused N_failed N_fallback characters input_tokens output_tokens {
        local `s' = real("`r(`s')'")
    }
    local served `r(served)'
    local context = real("`r(context)'")
    local problem `"`r(problem)'"'
    local address `"`r(address)'"'

    if `dry' {
        display as text "nothing was sent. A run would send " as result `N_to_send' as text " documents to " ///
            as result `"`address'"' as text ": " as result `characters' as text " characters with the codebook,"
        display as text "roughly " as result ceil(`characters' / 4) as text " input tokens. " ///
            as result `N_cached' as text " documents are already in the cache; " as result `N_empty' as text " are empty."
        return scalar N_to_send = `N_to_send'
        return scalar N_cached = `N_cached'
        return scalar N_empty = `N_empty'
        return scalar characters = `characters'
        exit
    }

    _tx_dropvar `generate'
    rename `v' `generate'
    local i 0
    foreach c of local categories {
        local ++i
        local define `define' `i' "`c'"
    }
    capture label drop `generate'
    label define `generate' `define'
    label values `generate' `generate'
    quietly compress `generate'
    label variable `generate' `"coded by `model' (`provider')"'
    char `generate'[tx_llm_model] `"`served'"'
    char `generate'[tx_llm_date] "`c(current_date)'"

    display as text "coded now: " as result `N_coded' as text "   from the cache: " as result `N_cached' ///
        as text "   empty: " as result `N_empty'
    if `N_refused' > 0 display as text "refused by the model: " as result `N_refused' as text " (left missing)"
    if `N_failed' > 0 {
        display as text "failed: " as result `N_failed' as text `" (left missing; first problem: `problem')"'
    }
    if `N_fallback' > 0 {
        display as text "note: " as result `N_fallback' as text " documents were answered by another model than asked: " ///
            as result "`served'" as text " (nofallback prevents this)"
    }
    if `context' > 0 display as text "ollama was given room for " as result `context' as text " tokens, to read the longest document"
    if `N_coded' > 0 display as text "tokens: " as result `input_tokens' as text " in, " as result `output_tokens' as text " out"
    foreach s in N_coded N_cached N_empty N_refused N_failed N_fallback input_tokens output_tokens {
        return scalar `s' = ``s''
    }
    return local served `served'
end

* Several fields from each document: variables prefix_field, or with many a frame with one row per record.
*   tx llm extract [textvar] [if] [in], provider() model() codebook() fields(actor stance(favor against) year(number))
*       generate(prefix) | many frame(name)
program define _tx_llm_extract, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] [if] [in], PROVider(string) MODel(string) CODEbook(string) ///
        FIELDs(string asis) [GENerate(name) MANY FRAME(name) DRYrun CACHE(string) KEYFile(string) KEYEnv(string) ///
        BASEurl(string) EFFort(string) MAXTokens(integer 0) PARallel(integer 4) RETries(integer 5) ///
        TIMEout(integer 600) CONTEXTlength(integer 0) noFALLback REPLACE]
    if !inlist("`provider'", "anthropic", "openai", "ollama", "huggingface") {
        display as error "provider() takes anthropic, openai, ollama or huggingface"
        exit 198
    }
    * options that the provider would not see
    if "`provider'" == "ollama" & `"`effort'"' != "" {
        display as error "effort() is not used with provider(ollama)"
        exit 198
    }
    if "`provider'" != "ollama" & `contextlength' {
        display as error "contextlength() goes with provider(ollama)"
        exit 198
    }
    if "`provider'" != "anthropic" & "`fallback'" == "nofallback" {
        display as error "nofallback goes with provider(anthropic)"
        exit 198
    }

    * fields(name name(value value) name(number))
    local rest `"`fields'"'
    local names
    local spec
    local k 0
    while `"`=strtrim(`"`rest'"')'"' != "" {
        gettoken name rest : rest, parse(" ()")
        capture confirm name `name'
        if _rc | inlist("`name'", "obs", "record", "docid") {
            display as error `"fields(): `name' cannot be a field name"'
            exit 198
        }
        local ++k
        local names `names' `name'
        local type`k' text
        local values`k'
        gettoken next after : rest, parse(" ()")
        if `"`next'"' == "(" {
            gettoken word rest : after, parse(" ()")
            while `"`word'"' != ")" {
                if !ustrregexm(`"`word'"', "^[\p{L}\p{N}_-]+$") {
                    display as error "fields(): the values of `name' may contain only letters, digits, _ and -"
                    exit 198
                }
                local values`k' `values`k'' `word'
                gettoken word rest : rest, parse(" ()")
            }
            if "`values`k''" == "number" {
                local type`k' number
                local values`k'
            }
        }
        local one `name'|`type`k''
        foreach v of local values`k' {
            local one `one'|`v'
        }
        local spec `spec'`one';
    }
    local unique : list uniq names
    if !`k' | `: word count `unique'' != `k' {
        display as error "fields() needs one or more different names"
        exit 198
    }

    confirm file `"`codebook'"'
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
    local dry = "`dryrun'" != ""
    if "`many'" != "" {
        if "`generate'" != "" | (!`dry' & "`frame'" == "") {
            display as error "many puts the records in a frame: give frame(), not generate()"
            exit 198
        }
        if "`frame'" != "" {
            _tx_frame `frame', `replace'
            if "`frame'" == c(frame) {
                display as error "frame() must name another frame"
                exit 198
            }
        }
    }
    else {
        if "`frame'" != "" | (!`dry' & "`generate'" == "") {
            display as error "give generate(prefix); frame() is for many"
            exit 198
        }
        if "`generate'" != "" {
            foreach name of local names {
                confirm name `generate'_`name'
                if "`replace'" == "" confirm new variable `generate'_`name'
                if "`generate'_`name'" == "`text'" {
                    display as error "generate() would overwrite the text variable"
                    exit 198
                }
                if "`generate'_`name'" == "`: char _dta[tx_id]'" {
                    display as error "generate() would overwrite the variable that identifies the documents"
                    exit 198
                }
            }
        }
    }

    marksample touse, novarlist
    tempvar v
    tempfile out
    quietly generate double `v' = .
    foreach g in PROVIDER MODEL CODEBOOK CATEGORIES CACHE KEYFILE KEYENV BASE EFFORT MAXTOKENS NOFALLBACK FIELDS MANY OUT {
        global TX_LLM_`g'
    }
    global TX_LLM_PROVIDER `provider'
    global TX_LLM_MODEL : copy local model
    global TX_LLM_CODEBOOK : copy local codebook
    global TX_LLM_CACHE : copy local cache
    global TX_LLM_KEYFILE : copy local keyfile
    global TX_LLM_KEYENV : copy local keyenv
    global TX_LLM_BASE : copy local baseurl
    global TX_LLM_EFFORT : copy local effort
    global TX_LLM_MAXTOKENS `maxtokens'
    global TX_LLM_NOFALLBACK = "`fallback'" == "nofallback"
    global TX_LLM_FIELDS : copy local spec
    global TX_LLM_MANY = "`many'" != ""
    global TX_LLM_OUT : copy local out

    capture noisily _tx_llm `text' `v' if `touse', request(extract) args(`dry' `parallel' `retries' `timeout' `contextlength')
    local rc = _rc
    foreach g in PROVIDER MODEL CODEBOOK CATEGORIES CACHE KEYFILE KEYENV BASE EFFORT MAXTOKENS NOFALLBACK FIELDS MANY OUT {
        macro drop TX_LLM_`g'
    }
    if `rc' {
        if `rc' == 1 display as text "stopped; answers received so far are in the cache file, if you gave one"
        exit `rc'
    }
    foreach s in N_coded N_cached N_to_send N_empty N_refused N_failed N_fallback characters input_tokens output_tokens context {
        local `s' = real("`r(`s')'")
    }
    local served `r(served)'
    local problem `"`r(problem)'"'
    local address `"`r(address)'"'

    if `dry' {
        display as text "nothing was sent. A run would send " as result `N_to_send' as text " documents to " ///
            as result `"`address'"' as text ": " as result `characters' as text " characters with the instructions."
        display as text as result `N_cached' as text " documents are already in the cache; " as result `N_empty' ///
            as text " are empty."
        return scalar N_to_send = `N_to_send'
        return scalar N_cached = `N_cached'
        return scalar N_empty = `N_empty'
        exit
    }

    * the records, one line each, keyed by observation
    tempname records
    frame create `records'
    frame `records' {
        quietly import delimited using `"`out'"', delimiters("\t") varnames(1) case(preserve) stringcols(_all) ///
            bindquotes(nobind) stripquotes(no) encoding(utf-8)
        quietly destring obs record, replace
        local n = _N
    }
    local records_total `n'

    if "`many'" != "" {
        local id : char _dta[tx_id]
        capture confirm variable `id', exact
        if _rc | "`id'" == "" {
            tempvar id
            quietly generate long `id' = _n
            local idname docid
        }
        else local idname `id'
        if inlist("`idname'", "obs", "record") local idname docid
        frame `records': sort obs record
        mata: _tx_llm_ids("`records'", "`id'", "`idname'")
        frame `records': quietly drop obs
    }
    else {
        foreach name of local names {
            tempvar new_`name'
            quietly generate strL `new_`name'' = ""
        }
        local i 0
        foreach name of local names {
            mata: _tx_llm_fill("`records'", "`name'", "`new_`name''")
        }
    }

    local j 0
    foreach name of local names {
        local ++j
        if "`many'" != "" {
            frame `records': _tx_llm_type `name', type(`type`j'') values(`values`j'')
        }
        else {
            _tx_llm_type `new_`name'', type(`type`j'') values(`values`j'') labelname(`generate'_`name')
            _tx_dropvar `generate'_`name'
            rename `new_`name'' `generate'_`name'
            label variable `generate'_`name' `"`name', extracted by `model' (`provider')"'
            char `generate'_`name'[tx_llm_model] `"`served'"'
            char `generate'_`name'[tx_llm_date] "`c(current_date)'"
        }
    }
    if "`many'" != "" {
        capture frame drop `frame'
        frame rename `records' `frame'
    }

    display as text "read now: " as result `N_coded' as text "   from the cache: " as result `N_cached' ///
        as text "   empty: " as result `N_empty'
    if "`many'" != "" display as result `records_total' as text " records in frame " as result "`frame'"
    if `N_refused' > 0 display as text "refused by the model: " as result `N_refused' as text " (nothing extracted)"
    if `N_failed' > 0 display as text "failed: " as result `N_failed' as text `" (nothing extracted; first problem: `problem')"'
    if `N_fallback' > 0 display as text "note: " as result `N_fallback' as text " documents were answered by another model than asked"
    if `context' > 0 display as text "ollama was given room for " as result `context' as text " tokens, to read the longest document"
    if `N_coded' > 0 display as text "tokens: " as result `input_tokens' as text " in, " as result `output_tokens' as text " out"
    foreach s in N_coded N_cached N_empty N_refused N_failed N_fallback input_tokens output_tokens {
        return scalar `s' = ``s''
    }
    return scalar N_records = `records_total'
    return local served `served'
    return local fields `names'
end

* turns the string a model gave into the field's type
program define _tx_llm_type
    version 17.0
    syntax varname, type(string) [values(string) labelname(name)]
    if "`labelname'" == "" local labelname `varlist'
    if "`type'" == "number" {
        tempvar x
        quietly generate double `x' = real(`varlist')
        local label : variable label `varlist'
        quietly drop `varlist'
        rename `x' `varlist'
        quietly compress `varlist'
        exit
    }
    if "`values'" != "" {
        tempvar x
        quietly generate int `x' = .
        local i 0
        local define
        foreach v of local values {
            local ++i
            quietly replace `x' = `i' if `varlist' == "`v'"
            local define `define' `i' "`v'"
        }
        capture label drop `labelname'
        label define `labelname' `define'
        label values `x' `labelname'
        quietly drop `varlist'
        rename `x' `varlist'
        quietly compress `varlist'
        exit
    }
    quietly compress `varlist'
end

version 17.0
mata:
// the values of one field go back to the observations the records came from
void _tx_llm_fill(string scalar frame, string scalar field, string scalar var)
{
    string scalar here
    real colvector obs
    string colvector value
    real scalar i

    here = st_framecurrent()
    st_framecurrent(frame)
    obs = st_nobs() ? st_data(., "obs") : J(0, 1, .)
    value = st_nobs() ? st_sdata(., field) : J(0, 1, "")
    st_framecurrent(here)
    for (i = 1; i <= rows(obs); i++) st_sstore(obs[i], var, value[i])
}

// puts the identifier of the document in front of each record
void _tx_llm_ids(string scalar frame, string scalar var, string scalar name)
{
    string scalar here, type, format
    real colvector obs, x
    string colvector s
    real scalar isstr

    here = st_framecurrent()
    isstr = st_isstrvar(var)
    type = st_vartype(var)
    format = st_varformat(var)
    st_framecurrent(frame)
    obs = st_nobs() ? st_data(., "obs") : J(0, 1, .)
    st_framecurrent(here)
    if (isstr) s = st_sdata(obs, var)
    else x = st_data(obs, var)
    st_framecurrent(frame)
    if (isstr) {
        (void) st_addvar("strL", name)
        if (rows(obs)) st_sstore(., name, s)
    }
    else {
        (void) st_addvar(type, name)
        st_varformat(name, format)
        if (rows(obs)) st_store(., name, x)
    }
    stata("order " + name)
    st_framecurrent(here)
}
end
