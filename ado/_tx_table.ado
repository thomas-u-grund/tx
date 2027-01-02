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
            local wide = `big' & `w' > 244
            if `wide' quietly generate str244 `c' = ""
            else if `w' quietly generate str`w' `c' = ""
            else quietly generate double `c' = .
            if `big' {
                tempfile longer
                _tx_core `c', request(fill) args(`i' `"`longer'"')
                if `wide' {
                    quietly recast strL `c'
                    mata: _tx_long("`c'", st_local("longer"))
                }
            }
        }
        if !`big' _tx_core `columns', request(fill)
    }
end

version 17.0
mata:
// The values the plugin had to cut, each as a line "observation bytes" and the value itself.
void _tx_long(string scalar variable, string scalar path)
{
    real scalar h
    real rowvector at
    string matrix line

    h = fopen(path, "r")
    while ((line = fget(h)) != J(0, 0, "")) {
        at = strtoreal(tokens(line))
        st_sstore(at[1], variable, fread(h, at[2]))
    }
    fclose(h)
}
end
