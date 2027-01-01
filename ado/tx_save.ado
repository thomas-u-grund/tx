*! version 0.9.0
*   tx save filename [, objects(names) data replace]
program define tx_save, rclass
    version 17.0
    mata: st_local("cmdline", "tx save" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    syntax anything(name=filename id="file name") [, OBJects(string) DATA REPLACE]
    local filename `filename'
    mata: st_local("suffix", pathsuffix(st_local("filename")))
    if "`suffix'" == "" local filename `"`filename'.txdta"'
    capture confirm file `"`filename'"'
    if !_rc & "`replace'" == "" {
        display as error `"file `filename' already exists; use replace"'
        exit 602
    }

    local triples
    local saved
    foreach kind in tokens dtm emb stm clf {
        if `"$TX_DIR"' == "" continue
        local files : dir `"$TX_DIR"' files "*.`kind'", respectcase
        foreach f of local files {
            local name = substr("`f'", 1, strlen("`f'") - strlen(".`kind'"))
            if "`objects'" != "" & !`: list name in objects' continue
            local triples `"`triples' `kind' `name' "$TX_DIR/`f'""'
            * the record of how the object was made travels with it
            _tx_prov read `"$TX_DIR/`f'"'
            if "`r(found)'" == "1" local triples `"`triples' prov_`kind' `name' "$TX_DIR/`f'.prov""'
            local saved `saved' `name'
        }
    }
    local missing : list objects - saved
    if "`missing'" != "" {
        display as error "object(s) not found: `missing'"
        exit 111
    }
    if "`saved'" == "" & "`data'" == "" {
        display as error "there are no objects to save; the option data saves the dataset"
        exit 111
    }
    local count : word count `saved'
    if "`data'" != "" {
        if !c(k) {
            display as error "there is no dataset to save"
            exit 111
        }
        * preserve, so that the name and the changed flag of the data in memory stay as they are
        tempfile dataset
        preserve
        quietly save `"`dataset'"'
        restore
        local triples `"data dataset "`dataset'" `triples'"'
    }
    * and a record of the file itself
    local signature
    if "`data'" != "" {
        local text : char _dta[tx_text]
        local id : char _dta[tx_id]
        capture confirm variable `text' `id', exact
        if !_rc & "`text'" != "" & "`id'" != "" {
            tempvar all
            quietly generate byte `all' = 1
            _tx_prov signature `id' `text' `all'
            local signature `r(signature)'
        }
    }
    _tx_core, request(version)
    local tx_version `r(version)'
    local platform `r(platform)'
    local date = trim("`c(current_date)' `c(current_time)'")
    tempfile about
    mata: _tx_save_record(st_local("about"))
    local triples `"`triples' prov_file txfile "`about'""'

    * the list goes through a file: a plugin call takes only so many arguments
    tempfile list
    tempname h
    file open `h' using `"`list'"', write text
    local rest : copy local triples
    while `"`rest'"' != "" {
        gettoken kind rest : rest
        gettoken name rest : rest
        gettoken path rest : rest
        file write `h' `"`kind'"' _tab `"`name'"' _tab `"`path'"' _n
        local rest = trim(`"`rest'"')
    }
    file close `h'
    _tx_core, request(pack) args(`"`filename'"' `"@`list'"')
    local what = cond("`data'" != "", "the data and ", "")
    display as text "saved `what'" as result `count' as text " object(s) to " as result `"`filename'"'
    if "`data'" != "" display as text "(the file holds the data, texts included)"
    else display as text "(the file holds data derived from the texts; treat it as you treat them)"
    return local filename `"`filename'"'
    return local objects `saved'
end

version 17.0
mata:
void _tx_save_record(string scalar path)
{
    real scalar h, i
    string rowvector keys

    keys = ("cmdline", "tx_version", "platform", "date", "signature", "saved")
    h = fopen(path, "w")
    fput(h, "TXPROV1")
    for (i = 1; i <= cols(keys); i++) fput(h, keys[i] + char(9) + st_local(keys[i]))
    fclose(h)
}
end
