*! version 0.9.0
* Fills the lists of stored objects in a dialog box.
program define _tx_dialog
    version 17.0
    args dlg
    quietly tx dir
    foreach pair in dtm:dtms tokens:toks emb:embs stm:stms clf:clfs {
        gettoken kind list : pair, parse(":")
        local list = substr("`list'", 2, .)
        local names`kind' `r(`kind')'
    }
    foreach pair in dtm:dtms tokens:toks emb:embs stm:stms clf:clfs {
        gettoken kind list : pair, parse(":")
        local list = substr("`list'", 2, .)
        * a dialog has only the lists it uses
        capture .`dlg'_dlg.`list'.Arrdropall
        if _rc continue
        foreach name of local names`kind' {
            .`dlg'_dlg.`list'.Arrpush "`name'"
        }
    }
end
