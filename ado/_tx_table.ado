*! version 0.9.0
* Puts the table the plugin is holding into a new frame.
*   _tx_table framename, columns(names) widths(numbers) rows(#)     width 0 means numeric
program define _tx_table
    version 17.0
    syntax name(name=frame), Columns(string) Widths(numlist integer >=0) Rows(integer)
    * one very long word among many rows makes a column fixed at its width in every row, gigabytes: such
    * columns become strL, each as soon as it is filled
    local big 0
    foreach w of local widths {
        if `w' > 244 & `rows' * `w' > 100000000 local big 1
    }
    frame create `frame'
    frame `frame' {
        quietly set obs `rows'
        local i 0
        foreach c of local columns {
            local ++i
            local w : word `i' of `widths'
            if `w' quietly generate str`w' `c' = ""
            else quietly generate double `c' = .
            if `big' {
                _tx_core `c', request(fill) args(`i')
                if `w' > 244 quietly recast strL `c'
            }
        }
        if !`big' _tx_core `columns', request(fill)
    }
end
