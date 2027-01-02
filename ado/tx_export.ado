*! version 0.9.0
* Tokens or a word matrix as data, one row per token or per document and term.
*   tx export, tokens(name) | dtm(name)  frame(name) [replace]
program define tx_export, rclass
    version 17.0
    syntax [if] [in] [, FRAME(name) GENerate(name) VARiables(name) DTM(name) TOKens(name) TFIDF REPLACE]
    if ("`frame'" != "") + ("`generate'" != "") + ("`variables'" != "") != 1 {
        display as error "give one of frame(), generate() and variables()"
        exit 198
    }
    if "`generate'" != "" & "`tokens'" == "" {
        display as error "generate() writes the tokens of each document back; it needs tokens()"
        exit 198
    }
    if "`variables'" != "" & "`dtm'" == "" {
        display as error "variables() makes one variable per term; it needs dtm()"
        exit 198
    }
    if ("`dtm'" == "") == ("`tokens'" == "") {
        display as error "give one of dtm() and tokens()"
        exit 198
    }
    if "`tfidf'" != "" & "`dtm'" == "" {
        display as error "tfidf needs dtm()"
        exit 198
    }
    if "`frame'" != "" _tx_frame `frame', `replace'
    if "`dtm'" != "" _tx_object `dtm', kind(dtm)
    else _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    if `"`if'`in'"' != "" {
        tempfile part
        _tx_subset `if' `in', path(`"`path'"') saving(`"`part'"')
        local path `"`part'"'
    }
    if "`frame'" == "" {
        * into the data: documents are matched by their identifier, and the text must be unchanged
        _tx_source `"`path'"'
        local id `r(id)'
        local text `r(text)'
        * stops where a text is no longer the one the object was made from
        tempvar mark
        quietly generate byte `mark' = 0
        _tx_core `text' `id' `mark', request(indtm) args(`"`path'"')
        tempname long
        if "`dtm'" != "" quietly tx_export `if' `in', dtm(`dtm') frame(`long') `tfidf'
        else quietly tx_export `if' `in', tokens(`tokens') frame(`long')
        if "`generate'" != "" {
            if "`replace'" == "" confirm new variable `generate'
            if inlist("`generate'", "`id'", "`text'") {
                display as error "generate() would overwrite the text or identifier variable"
                exit 198
            }
            mata: _tx_joined("`long'", "`id'", "`generate'")
            display as text "variable " as result "`generate'" as text ": the tokens of " as result `N' as text " documents"
        }
        else {
            local value = cond("`tfidf'" != "", "tfidf", "count")
            * the documents of the dtm, also those with no term left: they get zeros, the others missing
            tempname docs
            _tx_core, request(export) args(`"`path'"' docs)
            _tx_table `docs', columns(`r(columns)') widths(`r(widths)') rows(`r(rows)')
            mata: _tx_columns("`long'", "`docs'", "`id'", "`value'", "`variables'", "`replace'" != "")
            display as result `P' as text " variables " as result "`variables'*" as text ", one per term (" ///
                as result "`value'" as text "); the term is in the variable label"
            return scalar N_variables = `P'
        }
        return scalar N = `N'
        exit
    }
    _tx_core, request(export) args(`"`path'"' `tfidf')
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'

    local numeric 0
    local id : char _dta[tx_id]
    if "`id'" != "" {
        capture confirm numeric variable `id', exact
        if !_rc local numeric 1
    }
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    if `numeric' frame `result': quietly destring docid, replace
    capture frame drop `frame'
    frame rename `result' `frame'
    display as text "frame " as result "`frame'" as text ": " as result `rows' as text " rows"
    return scalar N = `rows'
end

version 17.0
mata:
// docid of the frame named, as strings; and for every observation of the current data, its identifier likewise.
string colvector _tx_ids(string scalar name)
{
    // on no observations st_data() gives a 0 x 0 matrix, which strofreal() refuses
    if (!st_nobs()) return(J(0, 1, ""))
    if (st_isstrvar(name)) return(st_sdata(., name))
    return(strofreal(st_data(., name), "%18.0g"))
}

void _tx_joined(string scalar long_, string scalar idname, string scalar newvar)
{
    string scalar here
    string colvector id, doc, token, out
    transmorphic where
    real scalar i, r, n, width, first
    string scalar joined

    id = _tx_ids(idname)
    here = st_framecurrent()
    st_framecurrent(long_)
    doc = _tx_ids("docid")
    token = st_sdata(., "token")
    st_framecurrent(here)
    where = asarray_create()
    for (i = 1; i <= rows(id); i++) asarray(where, id[i], i)
    out = J(rows(id), 1, "")
    n = 0
    // the rows of a document come together and are joined in one step: adding one token at a time takes minutes
    first = 1
    for (i = 1; i <= rows(doc); i++) {
        if (i < rows(doc)) if (doc[i + 1] == doc[i]) continue
        if (asarray_contains(where, doc[i])) {
            r = asarray(where, doc[i])
            if (out[r] == "") n++
            joined = invtokens(token[|first \ i|]', " ")
            out[r] = out[r] == "" ? joined : out[r] + " " + joined
        }
        first = i + 1
    }
    if (_st_varindex(newvar) < .) st_dropvar(newvar)
    width = max((1 \ strlen(out)))
    i = st_addvar(width > 2045 ? "strL" : "str" + strofreal(width), newvar)
    st_sstore(., i, out)
    st_local("N", strofreal(n))
}

void _tx_columns(string scalar long_, string scalar docs_, string scalar idname, string scalar value, string scalar prefix,
    real scalar replace)
{
    string scalar here, name, stem
    string colvector id, doc, term, words, names, all
    real colvector x
    real matrix X
    transmorphic where, column, taken
    real scalar i, r, c, p, k
    real colvector seen

    id = _tx_ids(idname)
    here = st_framecurrent()
    st_framecurrent(long_)
    doc = _tx_ids("docid")
    term = st_sdata(., "term")
    x = st_data(., value)
    st_framecurrent(docs_)
    all = _tx_ids("docid")
    st_framecurrent(here)
    where = asarray_create()
    for (i = 1; i <= rows(id); i++) asarray(where, id[i], i)
    column = asarray_create()
    words = J(0, 1, "")
    for (i = 1; i <= rows(doc); i++) {
        if (!asarray_contains(where, doc[i]) | asarray_contains(column, term[i])) continue
        words = words \ term[i]
        asarray(column, term[i], rows(words))
    }
    p = rows(words)
    if (p == 0) {
        errprintf("no terms: none of the documents in the data has a word of the dtm\n")
        exit(2000)
    }
    // a legal name from each term; a number is added where two would be the same
    taken = asarray_create()
    names = J(p, 1, "")
    for (c = 1; c <= p; c++) {
        name = stem = ustrtoname(prefix + words[c])
        for (k = 2; asarray_contains(taken, name); k++) name = usubstr(stem, 1, 32 - strlen(strofreal(k))) + strofreal(k)
        asarray(taken, name, 1)
        names[c] = name
        if (_st_varindex(name) < . & !replace) {
            errprintf("variable %s already exists; give replace or another prefix\n", name)
            exit(110)
        }
        if (name == idname) {
            errprintf("variables() would overwrite the identifier variable\n")
            exit(198)
        }
    }
    if (p > st_numscalar("c(maxvar)") - st_nvar()) {
        errprintf("%g terms are more variables than Stata allows here; trim the dtm (mindocfreq(), maxterms())\n", p)
        exit(900)
    }
    X = J(rows(id), p, .)
    seen = J(rows(id), 1, 0)
    for (i = 1; i <= rows(all); i++) if (asarray_contains(where, all[i])) seen[asarray(where, all[i])] = 1
    for (r = 1; r <= rows(id); r++) if (seen[r]) X[r, .] = J(1, p, 0)
    for (i = 1; i <= rows(doc); i++) {
        if (!asarray_contains(where, doc[i])) continue
        X[asarray(where, doc[i]), asarray(column, term[i])] = x[i]
    }
    for (c = 1; c <= p; c++) {
        if (_st_varindex(names[c]) < .) st_dropvar(names[c])
        k = st_addvar(value == "count" ? "long" : "double", names[c])
        st_store(., k, X[, c])
        st_varlabel(k, usubstr(words[c], 1, 80))
    }
    st_local("P", strofreal(p))
    st_local("N", strofreal(sum(seen)))
}
end
