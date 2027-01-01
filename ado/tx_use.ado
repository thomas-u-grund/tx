*! version 0.9.0
*   tx use filename [, replace clear]
program define tx_use, rclass
    version 17.0
    syntax anything(name=filename id="file name") [, REPLACE CLEAR]
    local filename `filename'
    mata: st_local("suffix", pathsuffix(st_local("filename")))
    if "`suffix'" == "" local filename `"`filename'.txdta"'
    confirm file `"`filename'"'
    _tx_core, request(list) args(`"`filename'"')
    local entries `r(entries)'

    * every target is checked before anything is written
    local targets
    local names
    local data 0
    tempfile dataset about
    local records 0
    local saved_by
    foreach entry of local entries {
        gettoken kind name : entry, parse(":")
        local name = substr("`name'", 2, .)
        if substr("`kind'", 1, 5) == "prov_" {
            * a record: of the file itself, or of an object
            if "`kind'" == "prov_file" {
                local targets `"`targets' "`about'""'
                local saved_by `"`about'"'
            }
            else {
                _tx_object `name', kind(`=substr("`kind'", 6, .)') new replace
                local targets `"`targets' "`r(path)'.prov""'
            }
            continue
        }
        if "`kind'" == "data" {
            if `data' {
                display as error "damaged file: more than one dataset"
                exit 498
            }
            if c(changed) & c(k) & "`clear'" == "" error 4
            local data 1
            local targets `"`targets' "`dataset'""'
            continue
        }
        _tx_object `name', kind(`kind') new `replace'
        local targets `"`targets' "`r(path)'""'
        local names `names' `name'
    }
    * a record left by an object of the same name in this session must not stay
    foreach entry of local entries {
        gettoken kind name : entry, parse(":")
        local name = substr("`name'", 2, .)
        if inlist("`kind'", "tokens", "dtm", "emb", "stm", "clf") & `"$TX_DIR"' != "" capture erase `"$TX_DIR/`name'.`kind'.prov"'
    }
    if "`entries'" != "" {
        tempfile list
        tempname h
        file open `h' using `"`list'"', write text
        foreach t of local targets {
            file write `h' `"`t'"' _n
        }
        file close `h'
        _tx_core, request(unpack) args(`"`filename'"' `"@`list'"')
    }
    local count : word count `names'
    if `data' {
        use `"`dataset'"', clear
        * the data did not come from a file that a plain save should write to
        global S_FN
        global S_FNDATE
        display as text "data: " as result _N as text " observations, " as result c(k) as text " variables"
    }
    if `count' | !`data' display as text "loaded " as result `count' as text " object(s): " as result "`names'"
    if `"`saved_by'"' != "" {
        _tx_prov file `"`saved_by'"'
        mata: st_local("p_cmdline", st_global("r(cmdline)"))
        foreach k in tx_version platform date signature {
            local p_`k' `"`r(`k')'"'
        }
        display as text "saved " as result "`p_date'" as text " by tx " as result "`p_tx_version'" as text " (`p_platform')"
        return local saved_cmdline : copy local p_cmdline
        return local saved_version `p_tx_version'
        return local saved_platform `p_platform'
        return local saved_date `"`p_date'"'
        return local signature `p_signature'
    }
    return local objects `names'
end
