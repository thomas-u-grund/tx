*! version 0.9.0
* The only file that loads or calls the language model plugin (see _tx_core.ado for why).
program define _tx_llm, rclass
    version 17.0
    syntax [varlist(default=none)] [if] [in], Request(string) [ARGS(string asis)]
    local expected 16

    capture findfile txllm.plugin
    if _rc {
        display as error "tx: the language model plugin is not installed: type tx install (there is none for Windows yet)"
        exit 498
    }
    local path `"`r(fn)'"'
    capture program tx_llm_p, plugin using(`"`path'"')
    if _rc & _rc != 110 {
        local rc = _rc
        display as error `"tx: could not load `path' (error `rc')"'
        exit 498
    }
    capture plugin call tx_llm_p, version
    if _rc | "`tx_protocol'" != "`expected'" {
        display as error "tx: the language model plugin does not match these ado files; restart Stata, and type tx install if that does not help"
        exit 498
    }

    plugin call tx_llm_p `varlist' `if' `in', `request' `args'
    foreach key of local tx_keys {
        return local `key' `"`tx_`key''"'
    }
end
