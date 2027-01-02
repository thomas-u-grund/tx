*! version 0.9.0
* The only file that loads or calls the core plugin: a plugin declared in one ado file is visible
* only inside that file. The plugin sets local tx_<key> for each key it names in local tx_keys,
* and each comes back as r(<key>).
program define _tx_core, rclass
    version 17.0
    syntax [varlist(default=none)] [if] [in], Request(string) [ARGS(string asis)]
    local expected 17

    capture findfile txcore.plugin
    if _rc {
        display as error "tx: txcore.plugin not found; reinstall tx"
        exit 498
    }
    local path `"`r(fn)'"'
    * the lemma models of other languages that are installed, for the plugin to find
    foreach p in de:german fr:french es:spanish it:italian pt:portuguese nl:dutch sv:swedish no:norwegian da:danish fi:finnish ru:russian {
        gettoken code language : p, parse(":")
        local language = substr("`language'", 2, .)
        capture findfile tx_`code'.txlemma
        if !_rc global TX_LEMMA_`language' `"`r(fn)'"'
        else global TX_LEMMA_`language'
    }
    capture program tx_core, plugin using(`"`path'"')
    if _rc & _rc != 110 {
        local rc = _rc
        display as error `"tx: could not load `path' (error `rc')"'
        exit 498
    }
    capture plugin call tx_core, version
    if _rc | "`tx_protocol'" != "`expected'" {
        display as error "tx: the plugin in memory does not match these ado files; restart Stata, and reinstall tx if that does not help"
        exit 498
    }

    plugin call tx_core `varlist' `if' `in', `request' `args'
    foreach key of local tx_keys {
        return local `key' `"`tx_`key''"'
    }
end
