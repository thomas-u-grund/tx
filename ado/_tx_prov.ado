*! version 0.9.0
* The record of how a stored object was made. It is a small text file next to the object, <object>.prov,
* with one "key<tab>value" line each, after a first line TXPROV1. tx save and tx use carry it along.
*   _tx_prov write, object(path) [text(name) id(name) used(name) sources(names) seed(string) modelfile(string)
*       missing(string) docs(string) truncated(string)]
*   _tx_prov read path                  returns r(found) and r(<key>)
*   _tx_prov signature id text used  returns r(signature) of the documents
*   _tx_prov file path                  reads the record tx save writes of a whole file
*   _tx_prov stamp file                 returns r(checksum), a short mark of the content of a file
* The command, the effective options and the language resources come in the globals TX_P_COMMAND,
* TX_P_EFFECTIVE and TX_P_RESOURCES, so that nothing a user typed is macro-expanded again.
program define _tx_prov, rclass
    version 17.0
    gettoken what 0 : 0, parse(" ,")
    if "`what'" == "write" {
        _tx_prov_write `macval(0)'
    }
    else if "`what'" == "read" {
        _tx_prov_read `macval(0)'
        return add
    }
    else if "`what'" == "signature" {
        gettoken id 0 : 0
        gettoken text 0 : 0
        gettoken used 0 : 0
        * sorting inside must not move the state by which Stata breaks ties in the user's own sorts
        local ties `c(sortrngstate)'
        mata: st_local("signature", _tx_prov_signature("`id'", "`text'", "`used'"))
        set sortrngstate `ties'
        return local signature `signature'
    }
    else if "`what'" == "file" {
        * the record tx save writes of a whole file
        gettoken path 0 : 0
        mata: _tx_prov_get(st_local("path"))
        foreach k of local keys {
            return local `k' : copy local p_`k'
        }
    }
    else {
        _tx_prov_stamp `macval(0)'
        return add
    }
end

program define _tx_prov_stamp, rclass
    args path
    quietly checksum `"`path'"'
    return local checksum `"`=string(r(checksum), "%12.0f")':`=string(r(filelen), "%20.0f")'"'
end

program define _tx_prov_write
    syntax, OBJect(string) [TEXT(name) ID(name) USED(name) SOURCes(string asis) SEED(string) ///
        MODELfile(string) DOCs(string) MISSing(string) TRUNCated(string) EMPTY]
    _tx_core, request(version)
    local tx_version `r(version)'
    local platform `r(platform)'
    * the documents: a signature of identifiers and texts that does not depend on how the data are sorted
    local signature
    local n_data
    local n_docs `docs'
    local n_empty
    local n_excluded
    if "`used'" != "" {
        quietly count if `used'
        local n_used = r(N)
        if "`n_docs'" == "" local n_docs `n_used'
        _tx_prov signature `id' `text' `used'
        local signature `r(signature)'
        local n_data = _N
        local n_excluded = _N - `n_used' - cond("`missing'" == "", 0, `missing' + 0)
        quietly count if `used' & ustrtrim(`text') == ""
        local n_empty = r(N)
    }
    local model
    local model_checksum
    if `"`modelfile'"' != "" {
        mata: st_local("model", pathbasename(st_local("modelfile")))
        capture _tx_sha256 `"`modelfile'"'
        if !_rc local model_checksum sha256:`r(sha256)'
        else {
            _tx_prov stamp `"`modelfile'"'
            local model_checksum checksum:`r(checksum)'
        }
    }
    * the objects this one was made from
    local n_sources 0
    foreach s of local sources {
        local ++n_sources
        mata: st_local("base", pathbasename(st_local("s")))
        mata: st_local("kind", pathsuffix(st_local("s")))
        local kind = substr("`kind'", 2, .)
        local base = substr("`base'", 1, strlen("`base'") - strlen("`kind'") - 1)
        _tx_prov read `"`s'"'
        local about
        if "`r(found)'" == "1" {
            local about signature `r(signature)', made `r(date)' by tx `r(tx_version)'
            mata: st_local("source`n_sources'", "`kind' `base' (" + st_local("about") + ") with: " + st_global("r(command)"))
        }
        else local source`n_sources' `kind' `base' (no record of how it was made)
    }
    _tx_prov stamp `"`object'"'
    local object_checksum `r(checksum)'
    local date `c(current_date)' `c(current_time)'
    local date = trim("`date'")
    local stata_version `c(stata_version)'
    local os `c(os)' `c(machine_type)'
    if "`seed'" == "" local seed none
    if "`truncated'" == "" local truncated 0
    if "`missing'" == "" local missing 0
    mata: _tx_prov_put(st_local("object") + ".prov", strtoreal(st_local("n_sources")))
    macro drop TX_P_COMMAND TX_P_EFFECTIVE TX_P_RESOURCES
end

program define _tx_prov_read, rclass
    args object
    local found 0
    capture confirm file `"`object'.prov"'
    if !_rc {
        mata: _tx_prov_get(st_local("object") + ".prov")
        * a record left over from an earlier object of the same name does not count
        capture confirm file `"`object'"'
        if !_rc {
            _tx_prov stamp `"`object'"'
            if "`r(checksum)'" == "`p_object_checksum'" local found 1
        }
    }
    if `found' {
        foreach k of local keys {
            return local `k' : copy local p_`k'
        }
    }
    return local found `found'
end

version 17.0
mata:
string scalar _tx_prov_signature(string scalar id, string scalar text, string scalar used)
{
    real colvector rows, order_
    string colvector ids
    real scalar i, a, b, n, t, key
    string scalar one

    rows = selectindex(st_data(., used) :== 1)
    n = length(rows)
    if (!n) return("0:0")
    key = st_varindex(id)
    if (st_isstrvar(key)) ids = st_sdata(rows, key)
    else ids = strofreal(st_data(rows, key), "%21x")
    order_ = order(ids, 1)
    t = st_varindex(text)
    a = 1
    b = 2
    for (i = 1; i <= n; i++) {
        one = ids[order_[i]] + char(1) + st_sdata(rows[order_[i]], t)
        a = hash1(strofreal(a, "%12.0f") + char(1) + one)
        b = hash1(one + char(2) + strofreal(b, "%12.0f"))
    }
    return(strofreal(n, "%12.0f") + ":" + strofreal(a, "%12.0f") + "-" + strofreal(b, "%12.0f"))
}

void _tx_prov_put(string scalar path, real scalar sources)
{
    string rowvector keys
    string scalar value
    real scalar h, i

    keys = ("command", "effective", "resources", "signature", "n_data", "n_docs", "n_excluded", "n_missing",
            "n_empty", "n_truncated", "seed", "model", "model_checksum", "tx_version", "platform",
            "stata_version", "os", "date", "object_checksum")
    if (fileexists(path)) unlink(path)
    h = fopen(path, "w")
    fput(h, "TXPROV1")
    for (i = 1; i <= cols(keys); i++) {
        if (keys[i] == "command") value = st_global("TX_P_COMMAND")
        else if (keys[i] == "effective") value = st_global("TX_P_EFFECTIVE")
        else if (keys[i] == "resources") value = st_global("TX_P_RESOURCES")
        else if (keys[i] == "n_missing") value = st_local("missing")
        else if (keys[i] == "n_truncated") value = st_local("truncated")
        else value = st_local(keys[i])
        fput(h, keys[i] + char(9) + subinstr(subinstr(value, char(10), " "), char(13), " "))
    }
    for (i = 1; i <= sources; i++) fput(h, "source" + strofreal(i) + char(9) + st_local("source" + strofreal(i)))
    fclose(h)
}

// local p_<key> for every line, and local keys with their names
void _tx_prov_get(string scalar path)
{
    string colvector lines
    string scalar key
    real scalar i, at
    string rowvector keys

    lines = cat(path)
    keys = J(1, 0, "")
    if (!rows(lines)) return
    if (substr(lines[1], 1, 6) != "TXPROV") return
    for (i = 2; i <= rows(lines); i++) {
        at = strpos(lines[i], char(9))
        if (at < 2) continue
        key = substr(lines[i], 1, at - 1)
        keys = keys, key
        st_local("p_" + key, substr(lines[i], at + 1, .))
    }
    st_local("keys", invtokens(keys))
}
end
