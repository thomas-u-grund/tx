*! version 0.9.0
* Where a named object lives. Objects are files in a folder of their own for this Stata session.
*   _tx_object name, kind(tokens|dtm|emb|clf) [new replace]      returns r(path)
program define _tx_object, rclass
    version 17.0
    syntax anything(name=object), Kind(string) [NEW REPLACE]
    confirm name `object'
    if `: word count `object'' != 1 {
        display as error "name() takes one name"
        exit 198
    }
    if `"$TX_DIR"' == "" {
        if "`new'" == "" {
            display as error "`kind' object `object' not found"
            exit 111
        }
        tempfile stamp
        mata: st_local("base", pathbasename(st_local("stamp")))
        local now = string(clock("`c(current_date)' `c(current_time)'", "DMY hms"), "%20.0f")
        local dir `"`c(tmpdir)'/tx_`now'_`base'"'
        mkdir `"`dir'"'
        global TX_DIR `"`dir'"'
    }
    local path `"$TX_DIR/`object'.`kind'"'
    capture confirm file `"`path'"'
    local there = !_rc
    if "`new'" != "" {
        if `there' & "`replace'" == "" {
            display as error "`kind' object `object' already exists; use replace"
            exit 110
        }
    }
    else if !`there' {
        display as error "`kind' object `object' not found"
        exit 111
    }
    return local path `"`path'"'
end
