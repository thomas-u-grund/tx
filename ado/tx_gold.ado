*! version 0.9.0
* Hand coding.
*   tx gold sample [if] [in], n(#) generate(newvar) [by(varlist) seed(#) replace]
*   tx gold code [textvar] using file.html [if] [in], categories(words) [codebook(file) show(varlist) coder(name) noopen replace]
*   tx gold import using file.csv, generate(newvar) [replace]
* and of passages rather than whole documents:
*   tx gold code ..., passages
*   tx gold import using file.csv, frame(name) [replace]
*   tx gold words passageframe [passageframe ...], frame(name) [replace]
program define tx_gold, rclass
    version 17.0
    gettoken what 0 : 0, parse(" ,")
    if !inlist("`what'", "sample", "code", "import", "words") {
        display as error "tx gold takes sample, code, import or words"
        exit 198
    }
    _tx_gold_`what' `macval(0)'
    return add
end

program define _tx_gold_sample, rclass sortpreserve
    version 17.0
    syntax [if] [in], N(integer) GENerate(name) [BY(varlist) SEED(string) REPLACE]
    if `n' < 1 {
        display as error "n() must be at least 1"
        exit 198
    }
    local prob `generate'_p
    confirm name `prob'
    if "`replace'" == "" {
        confirm new variable `generate'
        confirm new variable `prob'
    }
    else {
        local used : list generate | prob
        local clash : list used & by
        local id : char _dta[tx_id]
        local text : char _dta[tx_text]
        local clash `clash' `: list used & id' `: list used & text'
        if "`=trim("`clash'")'" != "" {
            display as error "generate() would overwrite `clash'"
            exit 198
        }
    }
    marksample touse, novarlist
    if "`by'" != "" markout `touse' `by', strok
    quietly count if `touse'
    if !r(N) error 2000

    if "`seed'" != "" set seed `seed'
    * drawing in the order of the identifier makes the sample independent of how the data are sorted
    local id : char _dta[tx_id]
    if "`id'" != "" {
        capture isid `id'
        if !_rc sort `id'
    }
    tempvar u pick p
    quietly generate double `u' = runiform() if `touse'
    sort `touse' `by' `u'
    * 0 also outside if and in (and where by() is missing), so that "if newvar" selects the sample; the
    * probability stays missing there, which is how tx ppi and tx dsl know these documents
    quietly by `touse' `by': generate byte `pick' = _n <= `n' & `touse'
    quietly by `touse' `by': generate double `p' = min(`n', _N) / _N if `touse'

    _tx_dropvar `generate'
    _tx_dropvar `prob'
    rename `pick' `generate'
    rename `p' `prob'
    label variable `generate' "selected for hand coding"
    label variable `prob' "probability of selection"
    char `generate'[tx_prob] `prob'
    quietly count if `touse'
    local total = r(N)
    quietly count if `generate' == 1
    local drawn = r(N)
    display as result `drawn' as text " of " as result `total' as text " documents drawn for hand coding (" ///
        as result "`generate'" as text "); probabilities in " as result "`prob'"
    return scalar N = `total'
    return scalar n = `drawn'
end

program define _tx_gold_code, rclass
    version 17.0
    syntax [varlist(default=none max=1 string)] using/ [if] [in], CATegories(string) [CODEbook(string) SHOW(varlist) ///
        CODER(string) NOOPEN REPLACE PASSages]
    if "`varlist'" != "" _tx_data, text(`varlist')
    else _tx_data
    local text `r(text)'
    local id `r(id)'
    mata: st_local("bad", strofreal(strpos(st_local("categories"), char(96)) | strpos(st_local("categories"), char(36))))
    if `bad' {
        display as error "category names may contain only letters, digits, _ and -"
        exit 198
    }
    local k : word count `categories'
    local unique : list uniq categories
    if `k' < 2 | `k' != `: word count `unique'' {
        display as error "categories() needs at least two different words"
        exit 198
    }
    foreach c of local categories {
        if !ustrregexm("`c'", "^[\p{L}\p{N}_-]+$") {
            display as error "category names may contain only letters, digits, _ and -"
            exit 198
        }
    }
    mata: st_local("suffix", pathsuffix(st_local("using")))
    if "`suffix'" == "" local using `"`using'.html"'
    if "`replace'" == "" confirm new file `"`using'"'
    if `"`codebook'"' != "" confirm file `"`codebook'"'
    marksample touse, novarlist
    quietly count if `touse'
    local n = r(N)
    if !`n' {
        display as error "no documents to code"
        exit 2000
    }
    if `n' > 5000 {
        display as error "more than 5,000 documents; draw a sample first with tx gold sample"
        exit 198
    }
    quietly findfile `=cond("`passages'" != "", "tx_gold_passages.html", "tx_gold_page.html")'
    local template `"`r(fn)'"'
    mata: _tx_gold_page()
    display as result `n' as text " documents ready for coding in " as result `"`using'"'
    * the page adds the coder to the name of the file it saves
    local who = ustrregexra(`"`coder'"', "[^A-Za-z0-9_-]", "")
    if "`who'" != "" local stem `"`stem'_`who'"'
    display as text "code them in the browser, press " as result "Save codes" as text ", then:"
    local into = cond("`passages'" != "", "frame(passages)", "generate(hand)")
    display as text "    " as result `"tx gold import using "`stem'.csv", `into'"'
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

program define _tx_gold_import, rclass
    version 17.0
    syntax using/, [GENerate(name) FRAME(name) REPLACE]
    if ("`generate'" == "") == ("`frame'" == "") {
        display as error "give generate() for codes of whole documents, or frame() for a file of passages"
        exit 198
    }
    mata: st_local("suffix", pathsuffix(st_local("using")))
    if "`suffix'" == "" local using `"`using'.csv"'
    capture confirm file `"`using'"'
    if _rc {
        * a browser saves into its downloads folder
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
    if "`frame'" != "" {
        _tx_gold_passages `"`using'"' `frame' `id' `text' "`replace'"
        return add
        exit
    }
    * the notes, if there are any, go into generate()_note
    if "`replace'" == "" {
        confirm new variable `generate'
        confirm new variable `generate'_note
    }
    if inlist("`generate'", "`id'", "`text'") | inlist("`generate'_note", "`id'", "`text'") {
        display as error "generate() would overwrite the text or identifier variable"
        exit 198
    }
    tempname codes
    frame create `codes'
    frame `codes' {
        quietly import delimited using `"`using'"', varnames(1) stringcols(_all) encoding(utf-8) bindquotes(strict) ///
            maxquotedrows(unlimited)
        capture confirm variable start, exact
        if !_rc {
            display as error "this file holds passages: give frame() instead of generate()"
            exit 198
        }
        foreach v in id code category note coder length categories {
            capture confirm variable `v', exact
            if _rc {
                display as error "this is not a file saved by the coding page of tx gold code"
                exit 459
            }
        }
        if !_N {
            display as error "the file holds no codes"
            exit 2000
        }
        local categories = categories[1]
        * import delimited keeps a doubled quote inside a quoted field as two
        foreach v in id note coder {
            quietly replace `v' = subinstr(`v', char(34) + char(34), char(34), .)
        }
    }
    tempvar value note
    quietly generate double `value' = .
    quietly generate strL `note' = ""
    mata: _tx_gold_merge("`codes'")
    if `unknown' {
        display as error "`unknown' coded documents are not in these data (identifier `id'); nothing was changed"
        exit 459
    }
    if `changed' {
        display as error "the text of `changed' coded documents has changed since the page was made; nothing was changed"
        exit 459
    }
    _tx_dropvar `generate'
    rename `value' `generate'
    local define
    local i 0
    foreach c of local categories {
        local ++i
        local define `"`define' `i' "`c'""'
    }
    capture label drop `generate'
    label define `generate' `define'
    label values `generate' `generate'
    label variable `generate' `"coded by hand`who'"'
    quietly compress `generate'
    quietly count if !missing(`generate')
    local n = r(N)
    display as result `n' as text " documents have a code in " as result "`generate'"
    if `notes' {
        _tx_dropvar `generate'_note
        rename `note' `generate'_note
        label variable `generate'_note "note of the coder"
        display as text "notes are in " as result "`generate'_note"
    }
    return scalar N = `n'
end

* The passages of a file saved by the coding page, one observation each, in a new frame. Texts read without a passage
* have one observation with no code.
program define _tx_gold_passages, rclass
    version 17.0
    args using frame id text replace
    _tx_frame `frame', `replace'
    tempname codes
    frame create `codes'
    local numeric 0
    capture confirm numeric variable `id', exact
    if !_rc local numeric 1
    frame `codes' {
        quietly import delimited using `"`using'"', varnames(1) stringcols(_all) encoding(utf-8) bindquotes(strict) ///
            maxquotedrows(unlimited)
        foreach v in id start end code category passage note coder length done categories {
            capture confirm variable `v', exact
            if _rc {
                display as error "this is not a file of passages saved by the coding page of tx gold code, passages"
                exit 459
            }
        }
        if !_N {
            display as error "the file holds no passages and no texts that were read"
            exit 2000
        }
        local categories = categories[1]
        foreach v in id passage note coder {
            quietly replace `v' = subinstr(`v', char(34) + char(34), char(34), .)
        }
    }
    mata: _tx_gold_check("`codes'", "`id'", "`text'")
    if `unknown' {
        display as error "`unknown' rows are of documents that are not in these data (identifier `id'); nothing was made"
        exit 459
    }
    if `changed' {
        display as error "`changed' rows do not fit the text, which has changed since the page was made; nothing was made"
        exit 459
    }
    frame `codes' {
        quietly destring start end code done, replace
        quietly drop length categories time
        capture confirm numeric variable code
        if _rc {
            quietly generate byte nocode = .
            drop code
            rename nocode code
        }
        foreach v in start end {
            capture confirm numeric variable `v'
            if _rc {
                quietly generate byte no = .
                drop `v'
                rename no `v'
            }
        }
        local define
        local i 0
        foreach c of local categories {
            local ++i
            local define `"`define' `i' "`c'""'
        }
        label define code `define'
        label values code code
        drop category
        rename id docid
        if `numeric' quietly destring docid, replace
        order docid start end code passage note coder done
        label variable start "first character of the passage"
        label variable end "last character of the passage"
        label variable done "the coder finished the text"
        char _dta[tx_categories] "`categories'"
        char _dta[tx_passages] 1
        sort docid start
        quietly compress
        quietly count if !missing(code)
        local n = r(N)
        mata: st_local("read", strofreal(_tx_gold_distinct("done")))
    }
    capture frame drop `frame'
    frame rename `codes' `frame'
    display as text "frame " as result "`frame'" as text ": " as result `n' as text " passages; " as result `read' ///
        as text " texts marked as done"
    return scalar N = `n'
    return scalar N_docs = `read'
end

* One observation per word of every text that all the coders finished, with each coder's code (0: none).
program define _tx_gold_words, rclass
    version 17.0
    syntax namelist(name=frames), FRAME(name) [REPLACE]
    _tx_data
    local id `r(id)'
    local text `r(text)'
    if `: list frame in frames' {
        display as error "frame() must be a new frame"
        exit 198
    }
    if `: word count `frames'' != `: word count `: list uniq frames'' {
        display as error "a frame is named twice"
        exit 198
    }
    local categories
    foreach f of local frames {
        confirm frame `f'
        frame `f': local passages : char _dta[tx_passages]
        frame `f': local these : char _dta[tx_categories]
        if "`passages'" == "" {
            display as error "frame `f' does not hold passages read by tx gold import"
            exit 459
        }
        if "`categories'" != "" & "`these'" != "`categories'" {
            display as error "the frames were coded with different categories"
            exit 459
        }
        local categories `these'
        if inlist("`f'", "docid", "word", "text") {
            display as error "a frame called `f' would clash with a variable of the result; rename the frame"
            exit 198
        }
    }
    _tx_frame `frame', `replace'
    local numeric 0
    capture confirm numeric variable `id', exact
    if !_rc local numeric 1
    tempname result
    local vars
    foreach f of local frames {
        local vars `vars' byte `f'
    }
    frame create `result' strL docid long(word start) strL text `vars'
    mata: _tx_gold_units(tokens("`frames'"), "`result'", "`id'", "`text'")
    frame `result' {
        if !_N {
            display as error "no text was marked as done by every coder"
            exit 2000
        }
        if `numeric' quietly destring docid, replace
        label define code 0 "none"
        local i 0
        foreach c of local categories {
            local ++i
            label define code `i' "`c'", add
        }
        foreach f of local frames {
            label values `f' code
            label variable `f' "code in frame `f'"
        }
        label variable word "number of the word in its text"
        label variable start "first character of the word"
        quietly compress
        local n = _N
    }
    capture frame drop `frame'
    frame rename `result' `frame'
    display as text "frame " as result "`frame'" as text ": " as result `n' as text " words"
    return scalar N = `n'
end

version 17.0
mata:
real scalar _tx_gold_distinct(string scalar done)
{
    string colvector id
    real colvector read

    read = st_data(., done)
    id = st_isstrvar("docid") ? st_sdata(., "docid") : strofreal(st_data(., "docid"), "%18.0g")
    id = select(id, read :== 1)
    return(rows(id) ? rows(uniqrows(id)) : 0)
}

string colvector _tx_gold_keys(string scalar idname)
{
    return(st_isstrvar(idname) ? st_sdata(., idname) : strofreal(st_data(., idname), "%18.0g"))
}

// Every row must be of a document in the data, whose text has the length it had and holds the passage where it was.
void _tx_gold_check(string scalar frame, string scalar idname, string scalar textname)
{
    string scalar here, part
    string colvector id, from, to, passage, length, key, text
    transmorphic where
    real scalar i, row, unknown, changed, a, b

    here = st_framecurrent()
    st_framecurrent(frame)
    id = st_sdata(., "id")
    from = st_sdata(., "start")
    to = st_sdata(., "end")
    passage = st_sdata(., "passage")
    length = st_sdata(., "length")
    st_framecurrent(here)
    key = _tx_gold_keys(idname)
    text = st_sdata(., textname)
    where = asarray_create()
    for (i = 1; i <= rows(key); i++) asarray(where, key[i], i)
    unknown = 0
    changed = 0
    for (i = 1; i <= rows(id); i++) {
        if (!asarray_contains(where, id[i])) {
            unknown++
            continue
        }
        row = asarray(where, id[i])
        if (strofreal(ustrlen(text[row]), "%12.0f") != length[i]) {
            changed++
            continue
        }
        if (from[i] == "") continue
        a = strtoreal(from[i])
        b = strtoreal(to[i])
        part = usubstr(text[row], a, b - a + 1)
        if (ustrregexra(part, "[\s\x00-\x1f]+", " ") != ustrregexra(passage[i], "[\s\x00-\x1f]+", " ")) changed++
    }
    st_local("unknown", strofreal(unknown))
    st_local("changed", strofreal(changed))
}

void _tx_gold_units(string rowvector frames, string scalar into, string scalar idname, string scalar textname)
{
    string scalar here, one, rest, word
    string colvector key, text, id, docs, words
    real colvector from, to, code, done, start, number
    real matrix codes
    transmorphic read, marks
    real scalar i, j, k, n, a, f, m, d, at
    real matrix list

    here = st_framecurrent()
    key = _tx_gold_keys(idname)
    text = st_sdata(., textname)
    read = asarray_create()
    marks = asarray_create()
    for (f = 1; f <= cols(frames); f++) {
        st_framecurrent(frames[f])
        id = st_isstrvar("docid") ? st_sdata(., "docid") : strofreal(st_data(., "docid"), "%18.0g")
        from = st_data(., "start")
        to = st_data(., "end")
        code = st_data(., "code")
        done = st_data(., "done")
        for (i = 1; i <= rows(id); i++) {
            one = strofreal(f) + " " + id[i]
            if (done[i] == 1) asarray(read, one, 1)
            if (code[i] >= .) continue
            if (asarray_contains(marks, one)) asarray(marks, one, asarray(marks, one) \ (from[i], to[i], code[i]))
            else asarray(marks, one, (from[i], to[i], code[i]))
        }
    }
    st_framecurrent(here)
    for (d = 1; d <= rows(key); d++) {
        for (f = 1; f <= cols(frames); f++) {
            if (!asarray_contains(read, strofreal(f) + " " + key[d])) break
        }
        if (f <= cols(frames)) continue
        // the words: runs of characters without white space
        rest = text[d]
        words = J(0, 1, "")
        start = J(0, 1, .)
        at = 0
        while (ustrregexm(rest, "[^\s\x00-\x1f]+")) {
            word = ustrregexs(0)
            a = ustrpos(rest, word)
            words = words \ word
            start = start \ at + a
            at = at + a + ustrlen(word) - 1
            rest = usubstr(rest, a + ustrlen(word), .)
        }
        m = rows(words)
        if (!m) continue
        codes = J(m, cols(frames), 0)
        for (f = 1; f <= cols(frames); f++) {
            one = strofreal(f) + " " + key[d]
            if (!asarray_contains(marks, one)) continue
            list = asarray(marks, one)
            for (j = 1; j <= rows(list); j++) {
                for (k = 1; k <= m; k++) {
                    if (start[k] <= list[j, 2] & start[k] + ustrlen(words[k]) - 1 >= list[j, 1]) codes[k, f] = list[j, 3]
                }
            }
        }
        number = (1::m)
        st_framecurrent(into)
        n = st_nobs()
        st_addobs(m)
        st_sstore((n + 1) :: (n + m), "docid", J(m, 1, key[d]))
        st_store((n + 1) :: (n + m), "word", number)
        st_store((n + 1) :: (n + m), "start", start)
        st_sstore((n + 1) :: (n + m), "text", words)
        for (f = 1; f <= cols(frames); f++) st_store((n + 1) :: (n + m), frames[f], codes[, f])
        st_framecurrent(here)
    }
}

string scalar _tx_json(string scalar s)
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

string colvector _tx_shown(string scalar name)
{
    real colvector x
    string scalar vl
    if (st_isstrvar(name)) return(st_sdata(., name, st_local("touse")))
    x = st_data(., name, st_local("touse"))
    vl = st_varvaluelabel(name)
    if (vl != "") if (st_vlexists(vl)) return(st_vlmap(vl, x) + (st_vlmap(vl, x) :== "") :* strofreal(x, "%18.0g"))
    return(strofreal(x, st_varformat(name)))
}

void _tx_gold_page()
{
    string colvector text, id, line, frame_html
    string rowvector cats, show
    string matrix shown
    string scalar file, stem, book, list, one
    real scalar h, i, j, k, n

    text = st_sdata(., st_local("text"), st_local("touse"))
    id = _tx_shown(st_local("id"))
    if (!st_isstrvar(st_local("id"))) id = strofreal(st_data(., st_local("id"), st_local("touse")), "%18.0g")
    n = rows(text)
    cats = tokens(st_local("categories"))
    show = tokens(st_local("show"))
    shown = J(n, cols(show), "")
    for (j = 1; j <= cols(show); j++) shown[, j] = _tx_shown(show[j])
    file = st_local("using")
    stem = pathrmsuffix(pathbasename(file)) + "_codes"
    st_local("stem", stem)
    book = ""
    if (st_local("codebook") != "") {
        line = cat(st_local("codebook"))
        for (i = 1; i <= rows(line); i++) book = book + line[i] + char(10)
    }
    list = ""
    for (i = 1; i <= cols(cats); i++) list = list + (i > 1 ? "," : "") + _tx_json(cats[i])
    frame_html = cat(st_local("template"))
    if (fileexists(file)) unlink(file)
    h = fopen(file, "w")
    for (i = 1; i <= rows(frame_html); i++) {
        if (!strpos(frame_html[i], "/*TXDATA*/null")) {
            fput(h, frame_html[i])
            continue
        }
        // the name of the page's memory in the browser: the documents and categories it was made with
        fput(h, "const data = {" + char(34) + "page" + char(34) + ":" + _tx_json(stem + ":" + strofreal(n) + ":" +
            strofreal(hash1(invtokens(id'), 1e9), "%12.0f") + ":" + invtokens(cats)) + "," +
            char(34) + "file" + char(34) + ":" + _tx_json(stem) + "," +
            char(34) + "coder" + char(34) + ":" + _tx_json(st_local("coder")) + "," +
            char(34) + "codebook" + char(34) + ":" + _tx_json(book) + "," +
            char(34) + "categories" + char(34) + ":[" + list + "]," + char(34) + "docs" + char(34) + ":[")
        for (j = 1; j <= n; j++) {
            one = "{" + char(34) + "id" + char(34) + ":" + _tx_json(id[j]) + "," + char(34) + "length" + char(34) + ":" +
                strofreal(ustrlen(text[j]), "%12.0f") + "," + char(34) + "show" + char(34) + ":["
            for (k = 1; k <= cols(show); k++)
                one = one + (k > 1 ? "," : "") + "[" + _tx_json(show[k]) + "," + _tx_json(shown[j, k]) + "]"
            one = one + "]," + char(34) + "text" + char(34) + ":" + _tx_json(text[j]) + "}" + (j < n ? "," : "")
            fput(h, one)
        }
        fput(h, "]};")
    }
    fclose(h)
}

void _tx_gold_merge(string scalar frame)
{
    string scalar here, idname
    string colvector id, code, note, coder, length, key, text
    real colvector value
    string colvector notes
    transmorphic where
    real scalar i, row, unknown, changed, written

    here = st_framecurrent()
    st_framecurrent(frame)
    id = st_sdata(., "id")
    code = st_sdata(., "code")
    note = st_sdata(., "note")
    coder = st_sdata(., "coder")
    length = st_sdata(., "length")
    st_framecurrent(here)
    idname = st_local("id")
    key = st_isstrvar(idname) ? st_sdata(., idname) : strofreal(st_data(., idname), "%18.0g")
    text = st_sdata(., st_local("text"))
    where = asarray_create()
    for (i = 1; i <= rows(key); i++) asarray(where, key[i], i)
    value = J(rows(key), 1, .)
    notes = J(rows(key), 1, "")
    unknown = 0
    changed = 0
    written = 0
    for (i = 1; i <= rows(id); i++) {
        if (!asarray_contains(where, id[i])) {
            unknown++
            continue
        }
        row = asarray(where, id[i])
        if (strofreal(ustrlen(text[row]), "%12.0f") != length[i]) changed++
        value[row] = strtoreal(code[i])
        notes[row] = note[i]
        written = written | note[i] != ""
    }
    st_local("unknown", strofreal(unknown))
    st_local("changed", strofreal(changed))
    st_local("notes", strofreal(written))
    st_local("who", rows(uniqrows(coder)) == 1 & coder[1] != "" ? " (" + coder[1] + ")" : "")
    if (unknown | changed) return
    st_store(., st_local("value"), value)
    st_sstore(., st_local("note"), notes)
}
end
