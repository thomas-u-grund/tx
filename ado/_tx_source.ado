*! version 0.9.0
* The data variables that belong to a stored object. Returns r(text) and r(id).
program define _tx_source, rclass
    version 17.0
    args path
    _tx_core, request(source) args(`"`path'"')
    local from `r(textvar)'
    _tx_data, text(`from')
    return local text `r(text)'
    return local id `r(id)'
end
