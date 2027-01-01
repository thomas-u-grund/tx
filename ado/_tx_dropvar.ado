*! version 0.9.0
* Drops a variable only if it exists under exactly this name. A plain drop accepts abbreviations, so it would
* remove, say, body when asked to make way for a new variable b.
program define _tx_dropvar
    version 17.0
    args name
    capture confirm variable `name', exact
    if _rc exit
    // no result takes the place of the variable that identifies the documents
    if "`name'" == "`: char _dta[tx_id]'" {
        display as error "`name' identifies the documents (tx set): choose another name for the new variable"
        exit 198
    }
    drop `name'
end
