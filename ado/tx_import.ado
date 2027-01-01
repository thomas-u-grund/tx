*! version 0.9.0
* One plain-text file, one document.
*   tx import "folder" [, pattern("*.txt") recursive generate(text) idname(filename) clear]
*   tx import "file.jsonl" [, clear]        JSON lines or a JSON array: one record, one observation
*   tx import "file.xml" [, record(tag) clear]
*   tx import "file.mbox"|"file.eml" [, quoted clear]   e-mail: one message, one observation (also a folder of them)
* Files ending in .docx, .odt, .rtf, .html and .epub are turned into plain text, those ending in .pdf read with txpdf.
program define tx_import, rclass
    version 17.0
    syntax anything(name=folder id="folder") [, PATtern(string) RECursive GENerate(name) IDName(name) RECORD(string) CLEAR OCR OCRALL QUOTed]
    local folder `folder'
    if "`ocrall'" != "" local ocr ocr
    if "`ocr'" != "" {
        // fail once and clearly, not once per file, where there is no OCR
        capture findfile txocr.plugin
        if _rc {
            display as error "tx: OCR is not installed: type tx install (it exists only for Macs with Apple silicon)"
            exit 601
        }
    }
    if `"`pattern'"' == "" local pattern "*.txt"
    if "`generate'" == "" local generate text
    if "`idname'" == "" local idname filename
    if "`generate'" == "`idname'" {
        display as error "generate() and idname() must differ"
        exit 198
    }
    if (c(N) > 0 | c(k) > 0) & "`clear'" == "" {
        display as error "there are data in memory; use clear"
        exit 4
    }
    local ending = lower(substr(`"`folder'"', strrpos(`"`folder'"', ".") + 1, .))
    if inlist("`ending'", "eml", "mbox") {
        confirm file `"`folder'"'
        tempfile list
        mata: _tx_mail_list(st_local("list"), st_local("folder"), st_local("folder"))
        _tx_mail `"`list'"' `generate' "`idname'" "" "`quoted'"
        return add
        exit
    }
    if inlist("`ending'", "json", "jsonl", "ndjson", "xml") {
        confirm file `"`folder'"'
        tempfile csv
        global TX_ARG : copy local folder
        global TX_ARG2 : copy local csv
        global TX_ARG3 : copy local record
        capture noisily _tx_core, request(convert) args(`=cond("`ending'" == "xml", "xml", "json")')
        local rc = _rc
        macro drop TX_ARG TX_ARG2 TX_ARG3
        if `rc' exit `rc'
        local n = `r(N)'
        import delimited using `"`csv'"', clear varnames(1) case(preserve) encoding(utf-8) bindquote(strict) ///
            maxquotedrows(unlimited) stringcols(_all)
        foreach v of varlist _all {
            quietly replace `v' = subinstr(`v', char(31), char(34), .)
            * numbers are stored as numbers only where nothing is lost: a long identifier or 007 stays text
            mata: st_local("number", strofreal(_tx_numbers("`v'")))
            if `number' {
                tempvar value
                local label : variable label `v'
                quietly generate double `value' = real(`v')
                order `value', before(`v')
                drop `v'
                rename `value' `v'
                label variable `v' `"`label'"'
                quietly compress `v'
            }
        }
        display as text "imported " as result `n' as text " record(s)"
        return scalar N = `n'
        exit
    }
    mata: st_local("there", strofreal(direxists(st_local("folder"))))
    if !`there' {
        display as error `"folder `folder' not found"'
        exit 601
    }
    local deep = "`recursive'" != ""
    tempname files
    mata: `files' = sort(_tx_files(st_local("folder"), "", st_local("pattern"), `deep'), 1)
    mata: st_local("n", strofreal(rows(`files')))
    if !`n' {
        mata: mata drop `files'
        display as error `"no files matching `pattern' in `folder'"'
        exit 601
    }
    * e-mail messages have variables of their own, so they are read by themselves
    mata: st_local("mails", strofreal(sum(ustrregexm(`files', "\.(eml|mbox)$", 1))))
    if `mails' {
        if `mails' < `n' {
            mata: mata drop `files'
            display as error `"e-mail files are read by themselves: name them in pattern(), as pattern("*.eml")"'
            exit 198
        }
        tempfile list
        mata: _tx_mail_list(st_local("list"), st_local("folder") :+ "/" :+ `files', `files')
        mata: mata drop `files'
        _tx_mail `"`list'"' `generate' "`idname'" "file" "`quoted'"
        return add
        exit
    }
    if "`quoted'" != "" {
        display as error "quoted goes with e-mail files"
        exit 198
    }
    clear
    quietly set obs `n'
    mata: _tx_store(`files', "`idname'")
    mata: mata drop `files'
    local root `"`folder'"'
    if !(substr(`"`root'"', 1, 1) == "/" | substr(`"`root'"', 2, 1) == ":") local root `"`c(pwd)'/`folder'"'
    * files that are not plain text are turned into it first
    tempvar kind
    quietly generate str8 `kind' = lower(substr(`idname', strrpos(`idname', ".") + 1, .)) if strpos(`idname', ".")
    quietly replace `kind' = "html" if inlist(`kind', "htm", "xhtml")
    quietly replace `kind' = "picture" if inlist(`kind', "png", "jpg", "jpeg", "bmp", "gif", "pnm", "pgm", "ppm")
    quietly replace `kind' = "" if !inlist(`kind', "docx", "pdf", "html", "rtf", "odt", "epub", "picture")
    quietly count if `kind' == "picture"
    if r(N) & "`ocr'" == "" {
        display as error "pictures of text are read with the option ocr"
        clear
        exit 198
    }
    quietly generate strL `generate' = fileread(`"`folder'/"' + `idname') if `kind' == ""
    quietly count if filereaderror(`generate')
    local failed = r(N)
    quietly replace `generate' = "" if filereaderror(`generate')
    forvalues i = 1/`n' {
        local is = `kind'[`i']
        if inlist("`is'", "docx", "html", "rtf", "odt", "epub") {
            local one = `idname'[`i']
            tempfile plain
            capture _tx_document `is' `"`root'/`one'"' `"`plain'"'
            if _rc local ++failed
            else quietly replace `generate' = fileread(`"`plain'"') in `i'
            capture erase `"`plain'"'
        }
    }
    local recognised 0
    forvalues i = 1/`n' {
        if `kind'[`i'] == "pdf" | `kind'[`i'] == "picture" {
            local one = `idname'[`i']
            tempfile plain
            if "`ocr'" == "" capture noisily _tx_pdf `"`root'/`one'"' `"`plain'"'
            else capture noisily _tx_ocr `"`root'/`one'"' `"`plain'"' `ocrall'
            local rc = _rc
            if `rc' == 0 & "`ocr'" != "" local recognised = `recognised' + r(ocr)
            if inlist(`rc', 601, 498, 1) exit `rc'
            if `rc' local ++failed
            else quietly replace `generate' = fileread(`"`plain'"') in `i'
            capture erase `"`plain'"'
        }
    }
    * a byte order mark is not part of the text
    quietly replace `generate' = substr(`generate', 4, .) if substr(`generate', 1, 3) == char(239) + char(187) + char(191)
    if "`ocr'" != "" display as text "pages read by character recognition: " as result `recognised'
    else {
        quietly count if `kind' == "pdf" & strtrim(`generate') == ""
        if r(N) display as text "note: " as result r(N) as text " PDF file(s) carry no text; if they are scans, add the option ocr"
    }
    display as text "imported " as result `n' as text " file(s) into " as result "`generate'" ///
        as text ", named in " as result "`idname'"
    if `failed' display as text "note: " as result `failed' as text " file(s) could not be read and are empty"
    return scalar N = `n'
    return scalar N_failed = `failed'
    if "`ocr'" != "" return scalar N_ocr = `recognised'
end

* One observation per e-mail message; folder is "file" when several files were given, else empty.
program define _tx_mail, rclass
    version 17.0
    args list generate idname several quoted
    tempfile csv
    global TX_ARG : copy local list
    global TX_ARG2 : copy local csv
    global TX_ARG3 = ("`quoted'" != "")
    capture noisily _tx_core, request(convert) args(mail)
    local rc = _rc
    macro drop TX_ARG TX_ARG2 TX_ARG3
    if `rc' exit `rc'
    local n = `r(N)'
    local unread = `r(N_charsets)'
    import delimited using `"`csv'"', clear varnames(1) case(preserve) encoding(utf-8) bindquote(strict) ///
        maxquotedrows(unlimited) stringcols(_all)
    if !`n' {
        display as error "no messages found"
        clear
        exit 2000
    }
    foreach v of varlist _all {
        quietly replace `v' = subinstr(`v', char(31), char(34), .)
    }
    quietly destring message attachments, replace
    quietly generate int day = date(date, "YMD"), after(date)
    drop date
    rename day date
    format date %td
    quietly generate double moment = clock(datetime, "YMDhms"), after(datetime)
    drop datetime
    rename moment datetime
    format datetime %tc
    label variable date "day, as the sender wrote it"
    label variable datetime "moment, in UTC"
    label variable message "number of the message in its file"
    quietly compress
    if "`several'" == "" drop file
    else if "`idname'" != "file" rename file `idname'
    if "`generate'" != "text" rename text `generate'
    display as text "imported " as result `n' as text " e-mail message(s)"
    if `unread' display as text "note: " as result `unread' ///
        as text " message(s) use a character set that is not converted; some characters are lost"
    return scalar N = `n'
end

* The text of a Word, web, Rich Text, OpenDocument or EPUB file, written to the file target. Three of them are zip
* archives.
program define _tx_document
    version 17.0
    args kind source target
    if inlist("`kind'", "html", "rtf") {
        global TX_ARG : copy local source
        global TX_ARG2 : copy local target
        capture noisily _tx_core, request(convert) args(`kind')
        local rc = _rc
        macro drop TX_ARG TX_ARG2
        if `rc' exit `rc'
        exit
    }
    tempname dir
    local work `"`c(tmpdir)'/`dir'"'
    mkdir `"`work'"'
    local here `"`c(pwd)'"'
    capture noisily {
        quietly cd `"`work'"'
        quietly copy `"`source'"' a.zip
        quietly unzipfile a.zip, replace
        if "`kind'" == "docx" global TX_ARG `"`work'/word/document.xml"'
        if "`kind'" == "odt" global TX_ARG `"`work'/content.xml"'
        if "`kind'" == "epub" global TX_ARG : copy local work
        global TX_ARG2 : copy local target
        _tx_core, request(convert) args(`kind')
    }
    local rc = _rc
    quietly cd `"`here'"'
    macro drop TX_ARG TX_ARG2
    mata: _tx_remove(st_local("work"))
    if `rc' exit `rc'
end

version 17.0
mata:
// Whether every value of a string variable is empty or a number that a double holds as written: no leading zero or
// plus sign, a whole number of at most 2^53, a decimal of at most 15 significant digits.
real scalar _tx_numbers(string scalar name)
{
    string colvector x
    string scalar value, digits
    real scalar i, number

    x = st_sdata(., name)
    for (i = 1; i <= rows(x); i++) {
        value = x[i]
        if (value == "") continue
        if (!ustrregexm(value, "^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$")) return(0)
        number = strtoreal(value)
        if (number >= .) return(0)
        if (ustrregexm(value, "^-?[0-9]+$")) {
            // 2^53 + 1 reads as 2^53, so the last number is compared as written
            if (abs(number) > 2^53 | (abs(number) == 2^53 & subinstr(value, "-", "") != "9007199254740992")) return(0)
            continue
        }
        digits = ustrregexra(value, "[eE].*$", "")
        if (strpos(digits, ".")) digits = ustrregexra(digits, "0+$", "")
        digits = ustrregexra(subinstr(subinstr(digits, "-", ""), ".", ""), "^0+", "")
        if (strlen(digits) > 15) return(0)
    }
    return(1)
}

// Paths, relative to root, of the files that match.
string colvector _tx_files(string scalar root, string scalar below, string scalar pattern, real scalar deep)
{
    string scalar here, rel
    string colvector found, folders, files
    real scalar i

    here = below == "" ? root : pathjoin(root, below)
    found = dir(here, "files", pattern)
    files = J(0, 1, "")
    for (i = 1; i <= rows(found); i++) {
        files = files \ (below == "" ? found[i] : below + "/" + found[i])
    }
    if (deep) {
        folders = dir(here, "dirs", "*")
        for (i = 1; i <= rows(folders); i++) {
            rel = below == "" ? folders[i] : below + "/" + folders[i]
            files = files \ _tx_files(root, rel, pattern, deep)
        }
    }
    return(files)
}

// Deletes a folder with everything in it.
void _tx_remove(string scalar path)
{
    string colvector found
    real scalar i
    found = dir(path, "files", "*", 1) \ dir(path, "files", ".*", 1)
    for (i = 1; i <= rows(found); i++) (void) _unlink(found[i])
    found = dir(path, "dirs", "*", 1)
    for (i = 1; i <= rows(found); i++) _tx_remove(found[i])
    (void) _rmdir(path)
}

// The list of message files for the plugin: path, tab, name.
void _tx_mail_list(string scalar list, string colvector paths, string colvector names)
{
    real scalar h, i
    h = fopen(list, "rw")
    for (i = 1; i <= rows(paths); i++) fput(h, paths[i] + char(9) + names[i])
    fclose(h)
}

void _tx_store(string colvector files, string scalar name)
{
    real scalar i
    i = st_addvar(max((1 \ strlen(files))), name)
    st_sstore(., i, files)
}
end
