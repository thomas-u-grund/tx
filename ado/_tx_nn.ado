*! version 0.9.0
* The only file that loads or calls the model plugin (see _tx_core.ado for why).
program define _tx_nn, rclass
    version 17.0
    syntax [varlist(default=none)] [if] [in], Request(string) [ARGS(string asis)]
    local expected 16

    capture findfile txnn.plugin
    if _rc {
        display as error "tx: the model plugin is not installed: type tx install (on a Mac it needs Apple silicon)"
        exit 498
    }
    local path `"`r(fn)'"'
    capture program tx_nn, plugin using(`"`path'"')
    if _rc & _rc != 110 {
        local rc = _rc
        display as error `"tx: could not load `path' (error `rc')"'
        exit 498
    }
    capture plugin call tx_nn, version
    if _rc | "`tx_protocol'" != "`expected'" {
        display as error "tx: the model plugin does not match these ado files; restart Stata, and type tx install if that does not help"
        exit 498
    }

    plugin call tx_nn `varlist' `if' `in', `request' `args'
    foreach key of local tx_keys {
        return local `key' `"`tx_`key''"'
    }
end
