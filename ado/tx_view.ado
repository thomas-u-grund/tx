*! version 0.9.0
* Read texts in the browser, with what tx found in them marked, and code them there.
*   tx view [textvar] [using file.html] [if] [in] [, show(varlist) highlight(words) dictionary(file) sentiment names
*       grammar keyness(varname) topics(framename) topicvars(stub) codes(framename) categories(words) coder(name)
*       noopen replace]
program define tx_view, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] [using/] [if] [in] [, SHOW(varlist) HIGHlight(string) ///
        DICTionary(string) SENTiment NAMes GRAMmar KEYness(varname) TOPics(name) TOPICVars(name) CODes(name) ///
        CATegories(string) CODER(string) NOOPEN REPLACE]
    if "`varlist'" != "" _tx_data, text(`varlist')
    else _tx_data
    local text `r(text)'
    local id `r(id)'
    if "`categories'" == "" local categories flag
    foreach c of local categories {
        if !ustrregexm("`c'", "^[\p{L}\p{N}_-]+$") {
            display as error "category names may contain only letters, digits, _ and -"
            exit 198
        }
    }
    if "`topicvars'" != "" & "`topics'" == "" {
        display as error "topicvars() goes with topics()"
        exit 198
    }
    if `"`using'"' == "" {
        tempfile stem
        local using `"`stem'.html"'
        local temporary 1
    }
    else {
        mata: st_local("suffix", pathsuffix(st_local("using")))
        if "`suffix'" == "" local using `"`using'.html"'
        if "`replace'" == "" confirm new file `"`using'"'
    }
    if `"`dictionary'"' != "" confirm file `"`dictionary'"'
    marksample touse, novarlist
    quietly count if `touse'
    local n = r(N)
    if !`n' {
        display as error "no documents to show"
        exit 2000
    }
    if `n' > 2000 {
        display as error "more than 2,000 documents; choose some with if or in, or draw a sample with tx gold sample"
        exit 198
    }
    local thetas
    if "`topics'" != "" {
        confirm frame `topics'
        if "`topicvars'" == "" local topicvars topic
        frame `topics' {
            foreach v in topic prob beta {
                capture confirm variable `v', exact
                if _rc {
                    display as error "topics() needs the frame made by frame() of tx lda or tx stm"
                    exit 459
                }
            }
            quietly summarize topic, meanonly
            local k = r(max)
        }
        forvalues j = 1/`k' {
            confirm numeric variable `topicvars'`j'
            local thetas `thetas' `topicvars'`j'
        }
    }
    if "`codes'" != "" {
        confirm frame `codes'
        frame `codes' {
            foreach v in docid start end code {
                confirm variable `v'
            }
        }
    }
    quietly findfile tx_view.html
    local template `"`r(fn)'"'

    * everything is worked out on a copy, so that the data stay as they are
    tempname work sentences types found tags
    local keep : list id | text
    local keep : list keep | show
    local keep : list keep | keyness
    local keep : list keep | thetas
    frame put `keep' if `touse', into(`work')
    frame `work' {
        char _dta[tx_id] `id'
        char _dta[tx_text] `text'
        capture noisily _tx_view_layers, text(`text') id(`id') work(`work') sentences(`sentences') types(`types') ///
            found(`found') tags(`tags') dictionary(`"`dictionary'"') `sentiment' `names' `grammar' keyness(`keyness')
        local rc = _rc
        if !`rc' {
            local cats `r(categories)'
            local groups `r(groups)'
            mata: _tx_view_page()
        }
    }
    capture _tx_object _txview, kind(tokens)
    if !_rc capture erase `"`r(path)'"'
    capture _tx_object _txview, kind(dtm)
    if !_rc capture erase `"`r(path)'"'
    if `rc' exit `rc'

    display as result `n' as text " documents in " as result `"`using'"'
    display as text "(the page holds the texts and works without the internet; notes and codes stay in the browser until you press " ///
        as result "Export codes" as text ")"
    // the page puts the name of the coder into the name of the file it saves
    local who = ustrregexra(`"`coder'"', "[^A-Za-z0-9_-]", "")
    local saves "`stem'"
    if "`who'" != "" local saves "`stem'_`who'"
    if "`temporary'" == "" display as text "after exporting (the file is where your browser puts downloads): " ///
        as result `"tx gold import using "`saves'.csv", frame(coded)"'
    else display as text "name a file with " as result "using" as text " to keep the page"
    if "`noopen'" == "" & "`c(mode)'" != "batch" {
        mata: st_local("full", pathisabs(st_local("using")) ? st_local("using") : pathjoin(pwd(), st_local("using")))
        if (c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1) shell open "`full'"
        else if "`c(os)'" == "Windows" winexec cmd /c start "" "`full'"
        else shell xdg-open "`full'" &
    }
    return scalar N = `n'
    return local filename `"`using'"'
end

* Run in the copy of the data: each layer comes from the tx command that does the analysis.
program define _tx_view_layers, rclass
    version 17.0
    syntax, text(name) id(name) work(name) sentences(name) types(name) found(name) tags(name) ///
        [dictionary(string) sentiment names grammar keyness(name)]
    quietly tx_token `text', name(_txview) nolower punct replace
    quietly tx_export, tokens(_txview) frame(`tags')
    if "`names'" != "" quietly tx_annotate, tokens(_txview) entities(`found')
    if "`grammar'" != "" {
        tempname annotated
        quietly tx_annotate, tokens(_txview) tagger(english) frame(`annotated')
        frame drop `tags'
        frame rename `annotated' `tags'
    }
    if `"`dictionary'"' != "" {
        quietly tx_dict `text' using `"`dictionary'"', generate(txv_) replace
        local categories
        foreach v in `r(variables)' {
            local categories `categories' `=substr("`v'", 5, .)'
        }
        return local categories `categories'
    }
    if "`sentiment'" != "" {
        quietly tx_sentiment `text', generate(txs_) replace
        quietly tx_reshape `text', unit(sentence) frame(`sentences')
        frame `sentences': quietly tx_sentiment `text', generate(txs_) replace
        * which words carry sentiment: each different word scored on its own
        frame copy `tags' `types'
        frame `types' {
            quietly replace token = ustrlower(token)
            keep token
            quietly duplicates drop
            quietly tx_sentiment token, generate(txs_) whole replace
            quietly keep if txs_compound != 0 & !missing(txs_compound)
        }
    }
    if "`keyness'" != "" {
        tempvar group
        _tx_labels `keyness', generate(`group')
        quietly generate strL txv_group = `group'
        quietly levelsof `group', local(groups)
        local g : word count `groups'
        if `g' < 2 | `g' > 10 {
            display as error "keyness() needs 2 to 10 groups among the documents shown"
            exit 198
        }
        quietly tx_dtm `text', name(_txview) stopwords(english) numbers(drop) replace
        local i 0
        foreach value of local groups {
            local ++i
            capture frame drop txv_key`i'
            quietly tx_keyness, dtm(_txview) by(`keyness') target(`"`value'"') frame(txv_key`i') top(1) replace
            local names_`i' `"`value'"'
        }
        return local groups `i'
        forvalues j = 1/`i' {
            char _dta[txv_group`j'] `"`names_`j''"'
        }
    }
end

version 17.0
mata:
string scalar _tx_view_q(string scalar s)
{
    string scalar t
    real scalar i
    t = subinstr(s, char(92), char(92) + char(92))
    t = subinstr(t, char(34), char(92) + char(34))
    t = subinstr(t, "<", char(92) + "u003c")
    t = subinstr(t, char(10), char(92) + "n")
    t = subinstr(t, char(13), char(92) + "r")
    t = subinstr(t, char(9), char(92) + "t")
    for (i = 1; i < 32; i++)
        if (i != 9 & i != 10 & i != 13) t = subinstr(t, char(i), " ")
    return(char(34) + t + char(34))
}

string scalar _tx_view_list(string colvector parts)
{
    real scalar i
    string scalar out
    out = ""
    for (i = 1; i <= rows(parts); i++) out = out + (i > 1 ? "," : "") + parts[i]
    return("[" + out + "]")
}

// the variable named, in the current frame, as strings; value labels are shown by their text
string colvector _tx_view_strings(string scalar name)
{
    string scalar label
    real colvector x
    string colvector out, text
    real colvector values
    real scalar i, j

    if (st_isstrvar(name)) return(st_sdata(., name))
    x = st_data(., name)
    out = strofreal(x, st_varformat(name))
    label = st_varvaluelabel(name)
    if (label != "") if (st_vlexists(label)) {
        st_vlload(label, values, text)
        for (i = 1; i <= rows(x); i++)
            for (j = 1; j <= rows(values); j++)
                if (values[j] == x[i]) out[i] = text[j]
    }
    return(strtrim(out))
}

string colvector _tx_view_ids(string scalar name)
{
    if (!st_nobs()) return(J(0, 1, ""))
    if (st_isstrvar(name)) return(st_sdata(., name))
    return(strofreal(st_data(., name), "%18.0g"))
}

// for the rows of each document, in the order of the rows: the values of one column, as a JSON list in an array
transmorphic _tx_view_by(string colvector doc, string colvector value)
{
    transmorphic a
    real scalar i
    a = asarray_create()
    asarray_notfound(a, "")
    for (i = 1; i <= rows(doc); i++)
        asarray(a, doc[i], asarray(a, doc[i]) + (asarray(a, doc[i]) == "" ? "" : ",") + value[i])
    return(a)
}

void _tx_view_page()
{
    string scalar here, idname, textname, file, stem, dict, line, one, head, kind, word
    string colvector id, text, doc, token, tag, part, html, entry, values, sid, stext
    string rowvector categories, show, thetas, codes_cat
    string matrix shown
    transmorphic tokens, marks, names, sent, coded, at
    real colvector x, b, sc, from, to, code, position, words, count
    real matrix counts, theta
    real scalar i, j, k, n, h, groups, cursor, where

    here = st_framecurrent()
    idname = st_local("id")
    textname = st_local("text")
    id = _tx_view_ids(idname)
    text = st_sdata(., textname)
    n = rows(id)
    show = tokens(st_local("show"))
    shown = J(n, cols(show), "")
    for (j = 1; j <= cols(show); j++) shown[, j] = _tx_view_strings(show[j])

    // words of each document, as tx cut them; with grammar, their word type
    st_framecurrent(st_local("tags"))
    doc = _tx_view_ids("docid")
    token = st_sdata(., "token")
    part = J(rows(token), 1, "")
    for (i = 1; i <= rows(token); i++) part[i] = _tx_view_q(token[i])
    tokens = _tx_view_by(doc, part)
    if (st_local("grammar") != "") {
        tag = st_sdata(., "tag")
        for (i = 1; i <= rows(tag); i++)
            part[i] = tag[i] == "NOUN" ? "N" : tag[i] == "PROPN" ? "P" : tag[i] == "VERB" ? "V" : tag[i] == "ADJ" ? "A" : "."
        marks = asarray_create()
        asarray_notfound(marks, "")
        for (i = 1; i <= rows(doc); i++) asarray(marks, doc[i], asarray(marks, doc[i]) + part[i])
    }
    st_framecurrent(here)

    if (st_local("names") != "") {
        st_framecurrent(st_local("found"))
        doc = _tx_view_ids("docid")
        part = J(rows(doc), 1, "")
        if (rows(doc)) {
            position = st_data(., "position")
            words = st_data(., "words")
            values = st_sdata(., "kind")
            for (i = 1; i <= rows(doc); i++)
                part[i] = "[" + strofreal(position[i]) + "," + strofreal(words[i]) + "," + _tx_view_q(values[i]) + "]"
        }
        names = _tx_view_by(doc, part)
        st_framecurrent(here)
    }

    categories = tokens(st_local("cats"))
    counts = J(n, cols(categories), 0)
    for (j = 1; j <= cols(categories); j++) counts[, j] = st_data(., "txv_" + categories[j])

    if (st_local("sentiment") != "") {
        sc = st_data(., "txs_compound")
        st_framecurrent(st_local("sentences"))
        sid = _tx_view_ids(idname)
        stext = st_sdata(., textname)
        x = st_data(., "txs_compound")
        st_framecurrent(here)
        // where each sentence starts, counted in characters
        sent = asarray_create()
        asarray_notfound(sent, "")
        at = asarray_create()
        for (i = 1; i <= n; i++) asarray(at, id[i], i)
        cursor = 1
        for (i = 1; i <= rows(sid); i++) {
            j = asarray(at, sid[i])
            if (i == 1) cursor = 1
            else if (sid[i] != sid[i - 1]) cursor = 1
            where = ustrpos(text[j], stext[i], cursor)
            if (!where | missing(x[i])) continue
            asarray(sent, sid[i], asarray(sent, sid[i]) + (asarray(sent, sid[i]) == "" ? "" : ",") +
                "[" + strofreal(where - 1) + "," + strofreal(ustrlen(stext[i])) + "," + strofreal(x[i], "%7.3f") + "]")
            cursor = where + ustrlen(stext[i])
        }
    }

    if (st_local("topics") != "") {
        thetas = tokens(st_local("thetas"))
        theta = st_data(., thetas)
    }
    if (st_local("codes") != "") {
        st_framecurrent(st_local("codes"))
        doc = _tx_view_ids("docid")
        from = st_data(., "start")
        to = st_data(., "end")
        code = st_data(., "code")
        head = st_varvaluelabel("code")
        part = J(rows(doc), 1, "")
        for (i = 1; i <= rows(doc); i++) {
            if (missing(code[i])) continue
            word = head == "" ? "" : st_vlmap(head, code[i])
            if (word == "") word = strofreal(code[i])
            part[i] = "[" + strofreal(from[i]) + "," + strofreal(to[i]) + "," + _tx_view_q(word) + "]"
        }
        coded = _tx_view_by(select(doc, part :!= ""), select(part, part :!= ""))
        st_framecurrent(here)
    }

    file = st_local("using")
    stem = pathrmsuffix(pathbasename(file)) + "_codes"
    st_local("stem", stem)
    html = cat(st_local("template"))
    if (fileexists(file)) unlink(file)
    h = fopen(file, "w")
    for (i = 1; i <= rows(html); i++) {
        if (!strpos(html[i], "/*TXDATA*/null")) {
            fput(h, html[i])
            continue
        }
        head = "const data = {" + char(34) + "page" + char(34) + ":" + _tx_view_q(stem + ":" + strofreal(n) + ":" +
            strofreal(hash1(invtokens(id'), 1e9), "%12.0f") + ":" + st_local("categories"))
        head = head + "," + char(34) + "file" + char(34) + ":" + _tx_view_q(stem)
        head = head + "," + char(34) + "coder" + char(34) + ":" + _tx_view_q(st_local("coder"))
        part = J(cols(tokens(st_local("categories"))), 1, "")
        for (j = 1; j <= rows(part); j++) part[j] = _tx_view_q(tokens(st_local("categories"))[j])
        head = head + "," + char(34) + "categories" + char(34) + ":" + _tx_view_list(part)
        fput(h, head)

        // words to search for at the start
        part = tokens(st_local("highlight"))'
        for (j = 1; j <= rows(part); j++) part[j] = _tx_view_q(part[j])
        fput(h, "," + char(34) + "highlight" + char(34) + ":" + (rows(part) ? _tx_view_list(part) : "[]"))

        dict = st_local("dictionary")
        if (dict != "") {
            part = cat(dict)
            for (j = 1; j <= rows(part); j++) part[j] = _tx_view_q(part[j])
            fput(h, "," + char(34) + "dictionary" + char(34) + ":" + _tx_view_list(part))
            part = J(cols(categories), 1, "")
            for (j = 1; j <= rows(part); j++) part[j] = _tx_view_q(categories[j])
            fput(h, "," + char(34) + "dictcats" + char(34) + ":" + _tx_view_list(part))
        }
        if (st_local("sentiment") != "") {
            st_framecurrent(st_local("types"))
            if (st_nobs()) {
                values = st_sdata(., "token")
                x = st_data(., "txs_compound")
                part = J(rows(values), 1, "")
                for (j = 1; j <= rows(values); j++) part[j] = _tx_view_q(values[j]) + ":" + (x[j] > 0 ? "1" : "-1")
                one = _tx_view_list(part)
                one = "{" + substr(one, 2, strlen(one) - 2) + "}"
            }
            else one = "{}"
            st_framecurrent(here)
            fput(h, "," + char(34) + "polarity" + char(34) + ":" + one)
        }
        groups = strtoreal(st_local("groups"))
        if (!missing(groups)) {
            fput(h, "," + char(34) + "keyness" + char(34) + ":{")
            for (k = 1; k <= groups; k++) {
                word = st_global("_dta[txv_group" + strofreal(k) + "]")
                st_framecurrent("txv_key" + strofreal(k))
                values = st_sdata(., "term")
                x = st_data(., "stat")
                b = st_data(., "logratio")
                // the terms this group uses unusually often, at most 60, the strongest first
                part = J(0, 1, "")
                for (j = 1; j <= rows(values) & rows(part) < 60; j++)
                    if (b[j] > 0 & x[j] >= 3.84) part = part \ _tx_view_q(values[j])
                st_framecurrent(here)
                st_framedrop("txv_key" + strofreal(k))
                fput(h, (k > 1 ? "," : "") + _tx_view_q(word) + ":" + (rows(part) ? _tx_view_list(part) : "[]"))
            }
            fput(h, "}")
        }
        if (st_local("topics") != "") {
            st_framecurrent(st_local("topics"))
            values = st_sdata(., "prob")
            x = st_data(., "topic")
            b = st_data(., "beta")
            part = J(rows(values), 1, "")
            for (j = 1; j <= rows(values); j++)
                part[j] = "[" + strofreal(x[j]) + "," + _tx_view_q(values[j]) + "," + strofreal(b[j], "%12.9f") + "]"
            st_framecurrent(here)
            fput(h, "," + char(34) + "topicwords" + char(34) + ":" + _tx_view_list(part))
        }

        fput(h, "," + char(34) + "docs" + char(34) + ":[")
        for (j = 1; j <= n; j++) {
            one = (j > 1 ? "," : "") + "{" + char(34) + "id" + char(34) + ":" + _tx_view_q(id[j])
            one = one + "," + char(34) + "length" + char(34) + ":" + strofreal(ustrlen(text[j]), "%12.0f")
            part = J(cols(show), 1, "")
            for (k = 1; k <= cols(show); k++) part[k] = "[" + _tx_view_q(show[k]) + "," + _tx_view_q(shown[j, k]) + "]"
            one = one + "," + char(34) + "show" + char(34) + ":" + (cols(show) ? _tx_view_list(part) : "[]")
            one = one + "," + char(34) + "tokens" + char(34) + ":[" + asarray(tokens, id[j]) + "]"
            if (st_local("grammar") != "") one = one + "," + char(34) + "tags" + char(34) + ":" + _tx_view_q(asarray(marks, id[j]))
            if (st_local("names") != "") one = one + "," + char(34) + "names" + char(34) + ":[" + asarray(names, id[j]) + "]"
            if (cols(categories)) {
                part = J(cols(categories), 1, "")
                for (k = 1; k <= cols(categories); k++) part[k] = strofreal(counts[j, k], "%12.0g")
                one = one + "," + char(34) + "counts" + char(34) + ":" + _tx_view_list(part)
            }
            if (st_local("sentiment") != "") {
                one = one + "," + char(34) + "score" + char(34) + ":" + (missing(sc[j]) ? "null" : strofreal(sc[j], "%7.3f"))
                one = one + "," + char(34) + "sentences" + char(34) + ":[" + asarray(sent, id[j]) + "]"
            }
            if (!missing(groups)) one = one + "," + char(34) + "group" + char(34) + ":" + _tx_view_q(_st_sdata(j, st_varindex("txv_group")))
            if (st_local("topics") != "") {
                part = J(cols(theta), 1, "")
                for (k = 1; k <= cols(theta); k++) part[k] = missing(theta[j, k]) ? "0" : strofreal(theta[j, k], "%7.4f")
                one = one + "," + char(34) + "theta" + char(34) + ":" + _tx_view_list(part)
            }
            if (st_local("codes") != "") one = one + "," + char(34) + "codes" + char(34) + ":[" + asarray(coded, id[j]) + "]"
            fput(h, one + "," + char(34) + "text" + char(34) + ":" + _tx_view_q(text[j]) + "}")
        }
        fput(h, "]};")
    }
    fclose(h)
}
end
