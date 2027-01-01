*! version 0.9.0
* The two letter code of a language whose tagger and lemmas come in a package of their own: r(code).
program define _tx_language, rclass
    version 17.0
    args language
    local code_german de
    local code_french fr
    local code_spanish es
    local code_italian it
    local code_portuguese pt
    local code_dutch nl
    local code_swedish sv
    local code_norwegian no
    local code_danish da
    local code_finnish fi
    local code_russian ru
    return local code `code_`language''
end
