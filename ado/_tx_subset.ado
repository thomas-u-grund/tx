*! version 0.9.0
* A temporary copy of a stored tokens object or matrix that holds the documents selected by if and in.
*   _tx_subset [if] [in], path(file of the object) saving(tempfile of the caller)
program define _tx_subset
    version 17.0
    syntax [if] [in], Path(string) SAVing(string)
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    marksample touse, novarlist
    _tx_core `text' `id' if `touse', request(subset) args(`"`path'"' `"`saving'"')
end
