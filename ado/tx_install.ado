*! version 0.9.0
program define tx_install, rclass
    // installs or updates all of tx with one command (net install, replace)
    version 17.0
    syntax [, from(string) LANGuages(string) noMENU]

    // the taggers and lemmas of other languages: those asked for, and those already installed, to update them
    local all german french spanish italian portuguese dutch swedish norwegian danish finnish russian
    if "`languages'" == "all" local languages `all'
    local unknown : list languages - all
    if "`unknown'" != "" {
        display as error "languages() takes all, or some of: `all'"
        exit 198
    }

    local packages tx txhelp txmenu txnn txllm txen txpdf txocr txdata gleanly

    // without from(): the place tx was installed from, as Stata recorded it
    if `"`from'"' == "" {
        _tx_install_source
        local from `"`r(from)'"'
    }
    if `"`from'"' == "" {
        display as error "tx install: give the folder or web address of tx in from()"
        exit 198
    }

    foreach l of local all {
        _tx_language `l'
        local code `r(code)'
        capture findfile tx_`code'.txlemma
        if !_rc | `: list l in languages' local packages `packages' tx`code'
    }

    // the parts that have no plugin for this computer are left out, and named
    // (console and batch Stata on a Mac report c(os) as Unix, so the machine type is read too)
    local mac = (c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1)
    local unavailable
    if !`mac' local unavailable txpdf txocr
    if c(os) == "Windows" local unavailable txocr
    if `mac' & !strpos(c(machine_type), "Silicon") local unavailable txnn txocr
    local unavailable : list packages & unavailable
    local packages : list packages - unavailable

    local done
    local failed
    foreach p of local packages {
        local where `"`from'"'
        // the example data are a folder of tx; gleanly has a repository of its own, beside that of tx
        if "`p'" == "txdata" local where `"`from'/`p'"'
        if "`p'" == "gleanly" {
            _tx_gleanly_place `"`from'"'
            local where `"`r(place)'"'
            // on disk, gleanly is there only if its repository was copied too; tx works without it
            if !ustrregexm(`"`where'"', "^https?://") {
                capture confirm file `"`where'/stata.toc"'
                if _rc {
                    display as text "gleanly, which {bf:tx gleanly} needs to collect texts, is not beside tx: left out"
                    continue
                }
            }
        }
        display as text "installing `p' ..."
        capture noisily quietly net install `p', from(`"`where'"') replace
        local rc = _rc
        // else the example data in a folder next to tx
        if `rc' & "`p'" == "txdata" {
            capture noisily quietly net install `p', from(`"`from'/../`p'"') replace
            local rc = _rc
        }
        if `rc' local failed `failed' `p'
        else local done `done' `p'
    }

    display as text _n "installed or updated: " as result "`done'"
    if "`unavailable'" != "" display as text "not available for this computer (`c(os)', `c(machine_type)'), left out: " as result "`unavailable'"
    if "`failed'" != "" display as error "not installed (see the messages above): `failed'"
    // no discard or restart needed: the programs of tx in memory are dropped, to be read again when used
    _tx_install_forget
    // the menu, now and at every start of Stata; without replace, as Stata can only add to its menu: a second
    // call would list everything twice
    if "`menu'" != "nomenu" & strpos(" `done' ", " txmenu ") capture noisily tx_menu, permanently
    display as text "ready: see {help tx}"
    return local from `"`from'"'
    return local failed "`failed'"
    return local unavailable "`unavailable'"
    return local installed "`done'"
    // the core is needed; a part that does not run here only leaves its commands out
    if strpos(" `failed' ", " tx ") exit 601
end

program define _tx_gleanly_place, rclass
    // where gleanly is, seen from where tx is: the folder stata/ of the repository gleanly beside that of tx, on disk
    // (<from>/../gleanly/stata) or on GitHub (the same owner and branch or tag)
    version 17.0
    args from
    local from = ustrregexra(`"`from'"', "/+$", "")
    if ustrregexm(`"`from'"', "^https?://(www\.)?txcommands\.org/net$") {
        return local place "https://raw.githubusercontent.com/thomas-u-grund/gleanly/main/stata"
    }
    else if ustrregexm(`"`from'"', "^(https?://raw\.githubusercontent\.com/[^/]+)/tx/(.+)$") {
        return local place `"`=ustrregexs(1)'/gleanly/`=ustrregexs(2)'/stata"'
    }
    else if ustrregexm(`"`from'"', "^(https?://github\.com/[^/]+)/tx/raw/(.+)$") {
        return local place `"`=ustrregexs(1)'/gleanly/raw/`=ustrregexs(2)'/stata"'
    }
    else return local place `"`from'/../gleanly/stata"'
end

program define _tx_install_forget
    // Drops the programs of tx and gleanly that Stata holds, so that the next call reads the new files. Unlike
    // discard, this keeps estimation results and graphs. tx and tx_install are running and cannot be dropped.
    version 17.0
    foreach letter in t _ g {
        local dir `"`c(sysdir_plus)'`letter'"'
        local files
        capture local files : dir `"`dir'"' files "*.ado", respectcase
        foreach f of local files {
            local name = substr("`f'", 1, strlen("`f'") - 4)
            if regexm("`name'", "^(tx|_tx_|gleanly|_gly)") & !inlist("`name'", "tx", "tx_install") capture program drop `name'
        }
    }
end

program define _tx_install_source, rclass
    // the last source of tx.pkg in stata.trk (lines "S <place>" then "N tx.pkg")
    version 17.0
    capture findfile stata.trk, path(PLUS)
    if _rc exit
    tempname fh
    local source
    local found
    file open `fh' using `"`r(fn)'"', read text
    file read `fh' line
    while r(eof) == 0 {
        if substr(`"`macval(line)'"', 1, 2) == "S " local source = substr(`"`macval(line)'"', 3, .)
        if `"`macval(line)'"' == "N tx.pkg" local found `"`source'"'
        file read `fh' line
    }
    file close `fh'
    return local from `"`found'"'
end
