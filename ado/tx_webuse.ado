*! version 0.9.0
* Example datasets.  tx webuse                     lists them
*                    tx webuse name [, clear]      loads one
*                    tx webuse set [url|folder]    where to fetch them from; nothing: the installed copies
program define tx_webuse, rclass
    version 17.0
    gettoken first rest : 0, parse(" ,")
    if "`first'" == "set" {
        local rest `rest'
        global TX_WEBUSE `"`rest'"'
        if `"`rest'"' == "" display as text "examples come from the installed copies (tx install)"
        else display as text "examples come from " as result `"`rest'"'
        exit
    }
    local names inaugural reviews comments messages residents statements housing housing_sample
    syntax [anything(name=name)] [, CLEAR]
    if "`name'" == "" {
        display as text "  inaugural    US presidents' inaugural addresses, one per speech"
        display as text "  reviews      15 invented product reviews with star ratings"
        display as text "  comments     invented comments to a council, some copied from a form letter"
        display as text "  messages     2,000 invented customer messages, marked as complaint or not"
        display as text "  residents    invented comments of residents on four subjects"
        display as text "  statements   invented claims of actors in an energy debate"
        display as text "  housing      31,166 contributions in the UK Parliament that mention housing, 2019-2026"
        display as text "  housing_sample   a random 3,000 of them, for trying things out"
        display as text "               (contains Parliamentary information licensed under the Open Parliament Licence v3.0)"
        display as text _newline "load one with " as result "tx webuse" as text " {it:name}" as text ", clear"
        return local names `names'
        exit
    }
    if !`: list name in names' {
        display as error `"there is no example `name'; type tx webuse for the list"'
        exit 601
    }
    if c(changed) & c(k) & "`clear'" == "" error 4
    // housing is kept zipped: GitHub takes no file over 100 MB
    local kind = cond("`name'" == "housing", "zip", "txdta")
    local file tx_`name'.`kind'
    tempfile got
    local got `"`got'.`kind'"'
    if `"$TX_WEBUSE"' != "" {
        capture copy `"$TX_WEBUSE/`file'"' `"`got'"'
        if _rc {
            display as error `"could not fetch $TX_WEBUSE/`file'"'
            exit 601
        }
    }
    else {
        * the installed copy, else the public copy in the tx repository (folder txdata)
        capture findfile `file'
        if !_rc quietly copy `"`r(fn)'"' `"`got'"'
        else {
            capture copy "https://raw.githubusercontent.com/thomas-u-grund/tx/main/txdata/`file'" `"`got'"'
            if _rc {
                display as error "the example datasets are not installed and could not be fetched; see {help tx webuse}"
                exit 601
            }
        }
    }
    if "`kind'" == "zip" {
        // unzipfile writes into the current folder: an empty temporary one, and back at once
        tempfile folder
        local folder `"`folder'_unzipped"'
        mkdir `"`folder'"'
        local here `"`c(pwd)'"'
        quietly cd `"`folder'"'
        capture quietly unzipfile `"`got'"'
        local rc = _rc
        quietly cd `"`here'"'
        erase `"`got'"'
        if `rc' {
            display as error "could not unpack `file'"
            exit `rc'
        }
        local got `"`folder'/tx_`name'.txdta"'
    }
    capture noisily tx_use `"`got'"', clear
    local rc = _rc
    erase `"`got'"'
    if "`kind'" == "zip" capture rmdir `"`folder'"'
    exit `rc'
end
