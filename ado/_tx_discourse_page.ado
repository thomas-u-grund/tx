*! version 0.9.0
* Coding discourse statements by hand.
*   tx discourse code [textvar] using file.html [if] [in], [actors(string) concepts(string) codebook(file)
*       show(varlist) coder(name) suggest(frame) noopen replace]
*   tx discourse import using file.csv, frame(name) [keep(varlist) replace]
program define _tx_discourse_page, rclass
    version 17.0
    gettoken what 0 : 0, parse(" ,")
    _tx_disc_`what' `macval(0)'
    return add
end

program define _tx_disc_code, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] using/ [if] [in], [ACTORs(string) CONcepts(string) CODEbook(string) ///
        SHOW(varlist) CODER(string) SUGgest(name) NOOPEN REPLACE]
    if "`varlist'" != "" _tx_data, text(`varlist')
    else _tx_data
    local text `r(text)'
    local id `r(id)'
    mata: st_local("suffix", pathsuffix(st_local("using")))
    if "`suffix'" == "" local using `"`using'.html"'
    if "`replace'" == "" confirm new file `"`using'"'
    if `"`codebook'"' != "" confirm file `"`codebook'"'
    local stancevar
    if "`suggest'" != "" {
        confirm frame `suggest'
        frame `suggest' {
            foreach v in `id' actor concept {
                capture confirm variable `v', exact
                if _rc {
                    display as error "suggest(): frame `suggest' needs the variables `id', actor, concept and agree or stance"
                    exit 111
                }
            }
            capture confirm numeric variable agree, exact
            if !_rc local stancevar agree
            else {
                capture confirm variable stance, exact
                if _rc {
                    display as error "suggest(): frame `suggest' has neither agree nor stance"
                    exit 111
                }
                local stancevar stance
            }
        }
    }
    marksample touse, novarlist
    quietly count if `touse'
    local n = r(N)
    if !`n' {
        display as error "no documents to code"
        exit 2000
    }
    if `n' > 5000 {
        display as error "more than 5,000 documents; code a sample"
        exit 198
    }
    quietly findfile tx_discourse_page.html
    local template `"`r(fn)'"'
    mata: _tx_disc_page()
    display as result `n' as text " documents ready for coding in " as result `"`using'"'
    display as text "code them in the browser, press " as result "Save statements" as text ", then:"
    display as text "    " as result `"tx discourse import using "`stem'.csv", frame(statements)"'
    display as text "(the page holds the texts; keep it as you keep them)"
    if "`noopen'" == "" & "`c(mode)'" != "batch" {
        mata: st_local("full", pathisabs(st_local("using")) ? st_local("using") : pathjoin(pwd(), st_local("using")))
        if (c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1) shell open `"`full'"'
        else if "`c(os)'" == "Windows" winexec cmd /c start "" `"`full'"'
        else shell xdg-open `"`full'"' &
    }
    return scalar N = `n'
    return local filename `"`using'"'
end

program define _tx_disc_import, rclass
    version 17.0
    syntax using/, FRAME(name) [KEEP(varlist) REPLACE]
    mata: st_local("suffix", pathsuffix(st_local("using")))
    if "`suffix'" == "" local using `"`using'.csv"'
    capture confirm file `"`using'"'
    if _rc {
        local downloads : environment HOME
        capture confirm file `"`downloads'/Downloads/`using'"'
        if _rc {
            display as error `"file `using' not found, here or in the Downloads folder"'
            exit 601
        }
        local using `"`downloads'/Downloads/`using'"'
    }
    _tx_data
    local id `r(id)'
    local text `r(text)'
    _tx_frame `frame', `replace'
    if "`frame'" == c(frame) {
        display as error "frame() must name another frame"
        exit 198
    }
    local taken actor concept agree quote coder
    foreach v in `id' `keep' {
        if `: list v in taken' {
            display as error "the statements have a variable of their own called `v'"
            exit 110
        }
    }
    tempname made docs
    frame create `made'
    frame `made' {
        quietly import delimited using `"`using'"', varnames(1) stringcols(_all) encoding(utf-8) bindquotes(strict) ///
            maxquotedrows(unlimited)
        foreach v in id actor concept agree quote coder length {
            capture confirm variable `v', exact
            if _rc {
                display as error "this is not a file saved by the page of tx discourse code"
                exit 459
            }
        }
        if !_N {
            display as error "the file holds nothing"
            exit 2000
        }
        foreach v in id actor concept quote coder {
            quietly replace `v' = subinstr(`v', char(34) + char(34), char(34), .)
        }
    }
    * the number of each row's document, to take its identifier and the variables asked for from the data
    mata: _tx_disc_rows("`made'")
    if `unknown' {
        display as error "`unknown' rows belong to documents that are not in these data (identifier `id'); nothing was read"
        exit 459
    }
    if `changed' {
        display as error "the text of `changed' rows has changed since the page was made; nothing was read"
        exit 459
    }
    preserve
    quietly generate long _tx_row = _n
    frame put _tx_row `id' `keep', into(`docs')
    restore
    frame `made' {
        quietly count if actor == ""
        local none = r(N)
        quietly drop if actor == ""
        drop id time length
        quietly destring agree, replace
        if _N {
            quietly frlink m:1 _tx_row, frame(`docs') generate(_tx_link)
            quietly frget `id' `keep', from(_tx_link)
            drop _tx_link
        }
        drop _tx_row
        capture order `id' actor concept agree
        quietly compress
        local n = _N
    }
    capture frame drop `frame'
    frame rename `made' `frame'
    display as result `n' as text " statements in frame " as result "`frame'" ///
        as text "; " as result `none' as text " documents were read and held none"
    display as text "    " as result "frame `frame': tx discourse, actor(actor) concept(concept) agree(agree) frame(ties)"
    return scalar N = `n'
    return scalar N_none = `none'
end

version 17.0
mata:
string scalar _tx_dj(string scalar s)
{
    string scalar t
    real scalar i
    // the backslash first; < so that no text can close the script element
    t = subinstr(s, char(92), char(92) + char(92))
    t = subinstr(t, char(34), char(92) + char(34))
    t = subinstr(t, "<", char(92) + "u003c")
    t = subinstr(t, char(10), char(92) + "n")
    t = subinstr(t, char(13), char(92) + "r")
    t = subinstr(t, char(9), char(92) + "t")
    for (i = 0; i < 32; i++)
        if (i != 9 & i != 10 & i != 13) t = subinstr(t, char(i), " ")
    return(char(34) + t + char(34))
}

string colvector _tx_dshown(string scalar name, string scalar touse)
{
    real colvector x
    string scalar vl
    if (st_isstrvar(name)) return(st_sdata(., name, touse))
    x = st_data(., name, touse)
    vl = st_varvaluelabel(name)
    if (vl != "") if (st_vlexists(vl)) return(st_vlmap(vl, x) + (st_vlmap(vl, x) :== "") :* strofreal(x, "%18.0g"))
    return(strofreal(x, st_varformat(name)))
}

string colvector _tx_dkeys(string scalar name, string scalar touse)
{
    if (st_isstrvar(name)) return(st_sdata(., name, touse))
    return(strofreal(st_data(., name, touse), "%18.0g"))
}

// a list typed by the user, separated by ; or , so that a name may have several words
string scalar _tx_dlist(string scalar words)
{
    string rowvector w
    string scalar out
    real scalar i
    w = tokens(subinstr(words, ";", ","), ",")
    out = ""
    for (i = 1; i <= cols(w); i++) {
        if (w[i] == "," | strtrim(w[i]) == "") continue
        out = out + (out == "" ? "" : ",") + _tx_dj(strtrim(w[i]))
    }
    return("[" + out + "]")
}

void _tx_disc_page()
{
    string colvector text, id, line, html, sid, actor, concept, word
    real colvector agree
    string rowvector show
    string matrix shown
    string scalar file, stem, book, one, here, frame, idname, q
    transmorphic suggested
    real scalar h, i, j, k, n

    q = char(34)
    idname = st_local("id")
    text = st_sdata(., st_local("text"), st_local("touse"))
    id = _tx_dkeys(idname, st_local("touse"))
    n = rows(text)
    show = tokens(st_local("show"))
    shown = J(n, cols(show), "")
    for (j = 1; j <= cols(show); j++) shown[, j] = _tx_dshown(show[j], st_local("touse"))

    // suggestions, for instance from tx llm extract
    suggested = asarray_create()
    frame = st_local("suggest")
    if (frame != "") {
        word = J(0, 1, "")
        here = st_framecurrent()
        k = st_local("stancevar") == "agree"
        st_framecurrent(frame)
        if (st_nobs()) {
            sid = st_isstrvar(idname) ? st_sdata(., idname) : strofreal(st_data(., idname), "%18.0g")
            actor = st_sdata(., "actor")
            concept = st_sdata(., "concept")
            agree = J(rows(sid), 1, .)
            if (k) agree = st_data(., "agree")
            else {
                if (st_isstrvar("stance")) word = st_sdata(., "stance")
                else word = st_vlmap(st_varvaluelabel("stance"), st_data(., "stance"))
                for (i = 1; i <= rows(word); i++) {
                    if (anyof(("favor", "for", "agree", "agrees", "support", "yes", "pro"), strlower(word[i]))) agree[i] = 1
                    if (anyof(("against", "disagree", "disagrees", "oppose", "no", "con"), strlower(word[i]))) agree[i] = 0
                }
            }
            for (i = 1; i <= rows(sid); i++) {
                if (actor[i] == "" | concept[i] == "" | !(agree[i] == 0 | agree[i] == 1)) continue
                one = "[" + _tx_dj(actor[i]) + "," + _tx_dj(concept[i]) + "," + strofreal(agree[i]) + "]"
                if (asarray_contains(suggested, sid[i])) asarray(suggested, sid[i], asarray(suggested, sid[i]) + "," + one)
                else asarray(suggested, sid[i], one)
            }
        }
        st_framecurrent(here)
    }

    file = st_local("using")
    stem = pathrmsuffix(pathbasename(file)) + "_statements"
    st_local("stem", stem)
    book = ""
    if (st_local("codebook") != "") {
        line = cat(st_local("codebook"))
        for (i = 1; i <= rows(line); i++) book = book + line[i] + char(10)
    }
    html = cat(st_local("template"))
    if (fileexists(file)) unlink(file)
    h = fopen(file, "w")
    for (i = 1; i <= rows(html); i++) {
        if (!strpos(html[i], "/*TXDATA*/null")) {
            fput(h, html[i])
            continue
        }
        fput(h, "const data = {" + q + "page" + q + ":" + _tx_dj(stem + ":" + strofreal(n) + ":" +
            strofreal(hash1(invtokens(id'), 1e9), "%12.0f")) + "," + q + "file" + q + ":" + _tx_dj(stem) + "," +
            q + "coder" + q + ":" + _tx_dj(st_local("coder")) + "," + q + "codebook" + q + ":" + _tx_dj(book) + "," +
            q + "actors" + q + ":" + _tx_dlist(st_local("actors")) + "," +
            q + "concepts" + q + ":" + _tx_dlist(st_local("concepts")) + "," + q + "docs" + q + ":[")
        for (j = 1; j <= n; j++) {
            one = "{" + q + "id" + q + ":" + _tx_dj(id[j]) + "," + q + "length" + q + ":" +
                strofreal(ustrlen(text[j]), "%12.0f") + "," + q + "show" + q + ":["
            for (k = 1; k <= cols(show); k++)
                one = one + (k > 1 ? "," : "") + "[" + _tx_dj(show[k]) + "," + _tx_dj(shown[j, k]) + "]"
            one = one + "]," + q + "suggested" + q + ":[" +
                (asarray_contains(suggested, id[j]) ? asarray(suggested, id[j]) : "") + "]," +
                q + "text" + q + ":" + _tx_dj(text[j]) + "}" + (j < n ? "," : "")
            fput(h, one)
        }
        fput(h, "]};")
    }
    fclose(h)
}

// gives every row of the file the observation number of its document
void _tx_disc_rows(string scalar frame)
{
    string scalar here
    string colvector id, length, key, text
    real colvector row
    transmorphic where
    real scalar i, unknown, changed

    here = st_framecurrent()
    key = st_isstrvar(st_local("id")) ? st_sdata(., st_local("id")) : strofreal(st_data(., st_local("id")), "%18.0g")
    text = st_sdata(., st_local("text"))
    where = asarray_create()
    for (i = 1; i <= rows(key); i++) asarray(where, key[i], i)
    st_framecurrent(frame)
    id = st_sdata(., "id")
    length = st_sdata(., "length")
    row = J(rows(id), 1, .)
    unknown = 0
    changed = 0
    for (i = 1; i <= rows(id); i++) {
        if (!asarray_contains(where, id[i])) {
            unknown++
            continue
        }
        row[i] = asarray(where, id[i])
        if (strofreal(ustrlen(text[row[i]]), "%12.0f") != length[i]) changed++
    }
    (void) st_addvar("long", "_tx_row")
    st_store(., "_tx_row", row)
    st_framecurrent(here)
    st_local("unknown", strofreal(unknown))
    st_local("changed", strofreal(changed))
}
end
