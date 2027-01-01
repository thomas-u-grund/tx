*! version 0.9.0
* Searches the text of each document for words, phrases or regular expressions.
*   tx find "pattern" ["pattern" ...] [if] [in] [, text(varname) generate(name) frame(name) regex without(strings)
*       all case positions replace]
program define tx_find, rclass
    version 17.0
    syntax anything(name=patterns id="pattern") [if] [in] [, TEXT(name) GENerate(name) FRAME(name) REGex ///
        WITHOUT(string asis) ALL CASE POSitions REPLACE]
    if "`positions'" != "" & "`generate'" == "" {
        display as error "positions needs generate()"
        exit 198
    }
    _tx_data, text(`text')
    local text `r(text)'
    local id `r(id)'
    marksample touse, novarlist
    quietly count if `touse'
    if r(N) == 0 error 2000
    local n = r(N)

    local k 0
    foreach p of local patterns {
        local ++k
        local p`k' : copy local p
        mata: st_local("blank", strofreal(strtrim(st_local("p")) == ""))
        if `blank' {
            display as error "an empty pattern matches everywhere: give a word, a phrase or an expression"
            exit 198
        }
    }
    local without `"`macval(without)'"'
    local x 0
    foreach p of local without {
        local ++x
        local x`x' : copy local p
        mata: st_local("blank", strofreal(strtrim(st_local("p")) == ""))
        if `blank' {
            display as error "without(): an empty pattern matches everywhere"
            exit 198
        }
    }
    if "`frame'" != "" _tx_frame `frame', `replace'

    * every name that will be written is checked before anything changes
    if "`generate'" != "" {
        local news `generate'
        forvalues j = 1/`k' {
            local news `news' `generate'_n`j'
            if "`positions'" != "" local news `news' `generate'_p`j'
        }
        foreach v of local news {
            confirm name `v'
            if "`replace'" == "" confirm new variable `v'
            if inlist("`v'", "`text'", "`id'") {
                display as error "generate() would overwrite the text or identifier variable"
                exit 198
            }
        }
    }
    tempname result
    mata: _tx_find()
    if "`generate'" != "" {
        label variable `generate' "tx find: `=cond("`all'" != "", "all", "any")' of the patterns"
    }

    display as text "documents searched: " as result `n' as text " (from `text')"
    display as text _col(3) "pattern" _col(36) "documents" _col(48) "matches"
    forvalues j = 1/`k' {
        * from Mata: a pattern with quotes, backticks or dollar signs is shown as typed
        mata: printf("{res}  %-30s", usubstr(st_local("p`j'"), 1, 30))
        display as result _col(36) %9.0fc `docs`j'' _col(48) %7.0fc `hits`j''
    }
    display as text "documents that count: " as result `found' as text ///
        `"`=cond(`x', " (none of the without() patterns)", "")'"'
    if "`frame'" != "" {
        capture frame drop `frame'
        frame rename `result' `frame'
    }
    return scalar N = `n'
    return scalar N_docs = `found'
    return scalar N_matches = `total'
end

version 17.0
mata:
// A word or phrase with * and ? as a regular expression over whole words.
string scalar _tx_wildcard(string scalar s)
{
    string scalar out, c, b
    real scalar i

    b = char(92)
    out = ""
    for (i = 1; i <= ustrlen(s); i++) {
        c = usubstr(s, i, 1)
        if (c == "*") out = out + "[" + b + "w'’]*"
        else if (c == "?") out = out + "[" + b + "w'’]"
        else if (c == " ") out = out + (usubstr(s, i - 1, 1) == " " ? "" : b + "s+")
        else if (strpos(".^$|()[]{}+" + b, c)) out = out + b + c
        else out = out + c
    }
    return("(?<![" + b + "w'’])(?:" + out + ")(?![" + b + "w'’])")
}

string scalar _tx_pattern(string scalar local_)
{
    string scalar rx

    rx = st_local(local_)
    if (st_local("regex") == "") rx = _tx_wildcard(strtrim(rx))
    if (st_local("case") == "") rx = "(?i)" + rx
    if (ustrregexm("", rx) < 0) {
        errprintf("not a regular expression: %s\n", st_local(local_))
        exit(198)
    }
    return(rx)
}

void _tx_find()
{
    string colvector text, marked, doc
    string scalar rx, mark, stop, hit, here, idname, part
    string rowvector pieces
    real colvector obs, found, excluded
    real matrix count, first
    real scalar k, x, n, j, i, p, q, at, total, rows_, groups
    string matrix out
    real matrix where

    k = strtoreal(st_local("k"))
    x = strtoreal(st_local("x"))
    obs = selectindex(st_data(., st_local("touse")))
    text = st_sdata(obs, st_local("text"))
    n = rows(obs)
    idname = st_local("id")
    doc = st_isstrvar(idname) ? st_sdata(obs, idname) : strofreal(st_data(obs, idname), "%18.0g")
    mark = char(1)
    stop = char(2)
    count = first = J(n, k, 0)
    out = J(64, 3, "")
    where = J(64, 2, .)
    rows_ = 0
    for (j = 1; j <= k; j++) {
        rx = _tx_pattern("p" + strofreal(j))
        marked = ustrregexra(text, rx, mark + char(36) + "0" + stop)
        for (i = 1; i <= n; i++) {
            // split once at the marks: cutting match after match off the front takes minutes on a long text
            pieces = ustrsplit(marked[i], mark)
            if (!cols(pieces)) continue
            at = 1 + ustrlen(pieces[1])
            for (p = 2; p <= cols(pieces); p++) {
                q = strpos(pieces[p], stop)
                hit = substr(pieces[p], 1, q - 1)
                count[i, j] = count[i, j] + 1
                if (first[i, j] == 0) first[i, j] = at
                if (st_local("frame") != "") {
                    // the first bracketed part of a regular expression, when it has one
                    part = ""
                    if (st_local("regex") != "") {
                        if (ustrregexm(hit, rx) == 1) part = ustrregexs(1)
                    }
                    if (rows_ == rows(out)) {
                        out = out \ J(rows_, 3, "")
                        where = where \ J(rows_, 2, .)
                    }
                    rows_++
                    out[rows_, .] = (doc[i], hit, part)
                    where[rows_, .] = (j, at)
                }
                at = at + ustrlen(pieces[p]) - 1
            }
        }
    }
    excluded = J(n, 1, 0)
    for (j = 1; j <= x; j++) {
        rx = _tx_pattern("x" + strofreal(j))
        excluded = excluded :| (ustrregexm(text, rx) :== 1)
    }
    found = st_local("all") != "" ? rowmin(count) :> 0 : rowmax(count) :> 0
    found = found :& !excluded
    total = sum(count)
    for (j = 1; j <= k; j++) {
        st_local("docs" + strofreal(j), strofreal(sum(count[, j] :> 0), "%18.0g"))
        st_local("hits" + strofreal(j), strofreal(sum(count[, j]), "%18.0g"))
    }
    st_local("found", strofreal(sum(found), "%18.0g"))
    st_local("total", strofreal(total, "%18.0g"))

    if (st_local("generate") != "") {
        _tx_put(st_local("generate"), "byte", obs, found)
        for (j = 1; j <= k; j++) {
            _tx_put(st_local("generate") + "_n" + strofreal(j), "long", obs, count[, j])
            st_varlabel(st_local("generate") + "_n" + strofreal(j), usubstr("matches of " + st_local("p" + strofreal(j)), 1, 80))
            if (st_local("positions") != "") {
                _tx_put(st_local("generate") + "_p" + strofreal(j), "long", obs, editvalue(first[, j], 0, .))
                st_varlabel(st_local("generate") + "_p" + strofreal(j), usubstr("first position of " + st_local("p" + strofreal(j)), 1, 80))
            }
        }
    }
    if (st_local("frame") != "") {
        here = st_framecurrent()
        st_framecreate(st_local("result"))
        st_framecurrent(st_local("result"))
        st_addobs(rows_)
        _tx_text("docid", out[|1, 1 \ max((rows_, 1)), 1|], rows_)
        (void) st_addvar("int", "pattern")
        (void) st_addvar("long", "position")
        if (rows_) st_store(., ("pattern", "position"), where[|1, 1 \ rows_, 2|])
        _tx_text("match", out[|1, 2 \ max((rows_, 1)), 2|], rows_)
        if (st_local("regex") != "") _tx_text("part", out[|1, 3 \ max((rows_, 1)), 3|], rows_)
        st_framecurrent(here)
    }
}

void _tx_put(string scalar name, string scalar type, real colvector obs, real colvector x)
{
    real scalar v

    if (_st_varindex(name) < .) st_dropvar(name)
    v = st_addvar(type, name)
    st_store(obs, v, x)
}

void _tx_text(string scalar name, string colvector x, real scalar n)
{
    real scalar v, width

    width = n ? max((1 \ strlen(x))) : 1
    v = st_addvar(width > 2045 ? "strL" : "str" + strofreal(width), name)
    if (n) st_sstore(., v, x)
}
end
