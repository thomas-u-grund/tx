*! version 0.9.0
* Installs model files, from disk or by download. Only download goes over the network.
*   tx setup                              list available and installed models
*   tx setup name, download [replace]     fetch a model of the list tx_models.csv from Hugging Face
*   tx setup name, from(file.gguf) [replace]
*   tx setup name, remove
program define tx_setup, rclass
    version 17.0
    syntax [name] [, FROM(string) REMOVE REPLACE DOWNLOAD]
    _tx_model
    local folder `"`r(folder)'"'
    if "`namelist'" == "" {
        if `"`from'`remove'`replace'`download'"' != "" {
            display as error "name the model"
            exit 198
        }
        local files
        capture local files : dir `"`folder'"' files "*.gguf", respectcase
        local names
        foreach f of local files {
            local names `names' `=substr("`f'", 1, strlen("`f'") - 5)'
        }
        local names : list sort names
        _tx_setup_list, installed(`names')
        local available `r(available)'
        display as text _newline "model folder: " as result `"`folder'"'
        local other : list names - available
        if "`names'" == "" display as text "  no models installed"
        else display as text "installed: " as result "`names'"
        if "`other'" != "" display as text "installed from your own files: " as result "`other'"
        return local models `names'
        return local available `available'
        return local folder `"`folder'"'
        exit
    }
    if "`download'" != "" {
        if `"`from'`remove'"' != "" {
            display as error "download cannot be combined with from() or remove"
            exit 198
        }
        _tx_setup_download `namelist', folder(`"`folder'"') `replace'
        return add
        exit
    }
    local target `"`folder'/`namelist'.gguf"'
    if "`remove'" != "" & "`replace'" != "" {
        display as error "replace is not used with remove"
        exit 198
    }
    if "`remove'" != "" {
        if `"`from'"' != "" {
            display as error "from() and remove cannot be combined"
            exit 198
        }
        confirm file `"`target'"'
        erase `"`target'"'
        display as text "removed " as result "`namelist'"
        exit
    }
    if `"`from'"' == "" {
        display as error "from(), download or remove is needed"
        exit 198
    }
    confirm file `"`from'"'
    if "`replace'" == "" {
        capture confirm file `"`target'"'
        if !_rc {
            display as error "model `namelist' is already installed; use replace"
            exit 602
        }
    }
    * a file that cannot be loaded is not installed
    _tx_nn, request(info) args(`"`from'"')
    local classes = real("`r(n_cls)'")
    local labels `r(labels)'
    local dim = real("`r(n_embd)'")
    capture mkdir `"`c(sysdir_personal)'"'
    capture mkdir `"`folder'"'
    quietly copy `"`from'"' `"`target'"', replace
    display as text "installed " as result "`namelist'" as text ": vectors of " as result `dim' _continue
    if `classes' >= 2 display as text ", classes " as result "`labels'"
    else display ""
    return local labels `labels'
    return scalar n_embd = `dim'
    return scalar n_cls = `classes'
end

* The curated list of models, read into the frame named: tx_models.csv, or the file in the global TX_CATALOG.
program define _tx_setup_catalog
    version 17.0
    args frame
    local path `"$TX_CATALOG"'
    if `"`path'"' == "" {
        capture findfile tx_models.csv
        if _rc {
            display as error "tx: the list of models (tx_models.csv) is not installed: type tx install"
            exit 601
        }
        local path `"`r(fn)'"'
    }
    frame create `frame'
    frame `frame': quietly import delimited using `"`path'"', delimiters(",") varnames(1) stringcols(_all) ///
        bindquotes(strict) encoding(utf-8)
end

program define _tx_setup_list, rclass
    version 17.0
    syntax [, INSTALLED(string)]
    tempname list
    _tx_setup_catalog `list'
    display as text "models that can be downloaded: " as result "tx setup {it:name}, download"
    display as text _newline "  name" _col(19) "for" _col(31) "size" _col(41) "licence" _col(53) "languages"
    local available
    frame `list' {
        forvalues i = 1/`=_N' {
            local name = name[`i']
            local available `available' `name'
            local has : list name in installed
            local mb = strtrim(string(real(size[`i']) / 1e6, "%9.0f")) + " MB"
            display as result cond(`has', "* ", "  ") "`name'" _col(19) as text task[`i'] _col(31) "`mb'" ///
                _col(41) licence[`i'] _col(53) languages[`i']
            display as text _col(19) purpose[`i']
        }
    }
    display as text "  * installed.  embedding: tx embed and tx topics;  zeroshot: tx classify, categories();  classify: tx classify"
    return local available `available'
end

* Downloads one model of the list: into name.gguf.part, which a later run continues; the file becomes name.gguf
* only when its sha256 is the listed one and it loads.
program define _tx_setup_download, rclass
    version 17.0
    syntax name, folder(string) [REPLACE]
    tempname list
    _tx_setup_catalog `list'
    frame `list' {
        quietly count if name == "`namelist'"
        if r(N) != 1 {
            display as error "`namelist' is not in the list of models; type tx setup to see it"
            exit 198
        }
        quietly keep if name == "`namelist'"
        foreach v in task size licence repo file revision sha256 original purpose languages note {
            local `v' = `v'[1]
        }
    }
    local base `"$TX_HF_BASE"'
    if `"`base'"' == "" local base "https://huggingface.co"
    local url `"`base'/`repo'/resolve/`revision'/`file'"'
    local target `"`folder'/`namelist'.gguf"'
    local part `"`target'.part"'
    * these go into a command of the operating system
    mata: st_local("bad", strofreal(sum(strpos(st_local("url") + st_local("part"), (char(34), char(36), char(96))))))
    if `bad' | strpos(`"`url'"', " ") | !(substr(`"`url'"', 1, 8) == "https://" | substr(`"`url'"', 1, 7) == "file://") {
        display as error "the address or the model folder holds characters that cannot be used in a download"
        exit 198
    }
    if !regexm("`sha256'", "^[0-9a-f]+$") | strlen("`sha256'") != 64 {
        display as error "the list of models has no valid sha256 for `namelist'"
        exit 198
    }
    local bytes = real("`size'")

    capture confirm file `"`target'"'
    if !_rc & "`replace'" == "" {
        _tx_sha256 `"`target'"'
        if "`r(sha256)'" != "`sha256'" {
            display as error "another file is installed as `namelist'; use replace"
            exit 602
        }
        display as text "`namelist' is installed already and matches the list; nothing downloaded"
        return local model `namelist'
        exit
    }
    * without the model plugin the file could be neither checked nor used
    _tx_nn, request(version)

    display as text "model:    " as result "`namelist'" as text ", `purpose' (`languages')"
    display as text "source:   " as result `"`url'"'
    display as text "original: " as result "`original'"
    display as text "size:     " as result strtrim(string(`bytes' / 1e6, "%9.0f")) " MB"
    display as text "licence:  " as result "`licence'"
    if `"`note'"' != "" display as text `"note:     `note'"'

    capture mkdir `"`c(sysdir_personal)'"'
    capture mkdir `"`folder'"'
    if "`replace'" != "" capture erase `"`part'"'
    mata: st_local("have", strofreal(_tx_setup_size(st_local("part")), "%15.0f"))
    if `have' > `bytes' {
        erase `"`part'"'
        local have -1
    }
    local why
    if `have' < `bytes' {
        if `have' > 0 display as text "continuing an earlier download"
        display as text "downloading; nothing is shown until it ends, which can take minutes"
        tempfile errors
        local curl = cond(c(os) == "Windows", "curl.exe", "curl")
        quietly shell `curl' -fLsS --retry 2 --connect-timeout 30 --speed-limit 1000 --speed-time 60 ///
            --proto "=https,file" --proto-redir "=https" -C - --stderr "`errors'" -o "`part'" "`url'"
        mata: st_local("have", strofreal(_tx_setup_size(st_local("part")), "%15.0f"))
        mata: st_local("why", _tx_setup_line(st_local("errors")))
    }
    if `have' < `bytes' {
        display as error "the download did not finish"
        if `"`why'"' != "" display as error `"`why'"'
        if `have' > 0 display as error "what arrived is kept: run the same command to continue, or add replace to start again"
        else capture erase `"`part'"'
        exit 631
    }
    _tx_sha256 `"`part'"'
    if "`r(sha256)'" != "`sha256'" {
        erase `"`part'"'
        display as error "the downloaded file is not the listed one (checksum differs); it was deleted, nothing was installed"
        exit 9
    }

    capture noisily _tx_nn, request(info) args(`"`part'"')
    local rc = _rc
    if !`rc' {
        local classes = real("`r(n_cls)'")
        local labels `r(labels)'
        local dim = real("`r(n_embd)'")
        local entails : list posof "entailment" in labels
        local first : word 1 of `labels'
        if "`task'" == "zeroshot" & !`entails' local rc 498
        if "`task'" == "classify" & (`classes' < 2 | "`first'" == "c1") local rc 498
        if "`task'" == "embedding" & `classes' >= 2 local rc 498
    }
    if `rc' {
        erase `"`part'"'
        display as error "the file matches the list but does not work as a model for `task'; nothing was installed"
        display as error "please report this: the entry `namelist' of the list is wrong"
        exit `rc'
    }
    quietly copy `"`part'"' `"`target'"', replace
    erase `"`part'"'
    display as text "installed " as result "`namelist'" as text ", checksum verified"
    return local model `namelist'
    return local labels `labels'
    return scalar n_embd = `dim'
    return scalar n_cls = `classes'
end


version 17.0
mata:
// bytes in a file, -1 if there is none
real scalar _tx_setup_size(string scalar path)
{
    real scalar fh, n

    if (!fileexists(path)) return(-1)
    fh = fopen(path, "r")
    fseek(fh, 0, 1)
    n = ftell(fh)
    fclose(fh)
    return(n)
}

string scalar _tx_setup_line(string scalar path)
{
    string colvector lines

    if (!fileexists(path)) return("")
    lines = cat(path)
    return(rows(lines) ? lines[rows(lines)] : "")
}
end
