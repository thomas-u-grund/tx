*! version 0.9.0
* r(table) from the first rows of a frame: the named numeric variables, rows named after terms.
program define _tx_matrix, rclass
    version 17.0
    syntax name(name=frame), COLumns(string) KEEP(name) [GROUP(name)]
    tempname M
    frame `frame' {
        quietly count if `keep'
        if r(N) {
            mata: _tx_table_matrix("`M'", "`columns'", "`keep'", "`group'")
            return matrix table = `M'
        }
    }
end

version 17.0
mata:
string colvector _tx_stripe(string colvector s)
{
    real scalar i
    for (i = 1; i <= rows(s); i++) {
        s[i] = subinstr(s[i], ".", "_")
        s[i] = subinstr(s[i], ":", "_")
        s[i] = subinstr(s[i], " ", "_")
        s[i] = subinstr(s[i], char(34), "_")
        s[i] = usubstr(s[i], 1, 32)
    }
    return(s)
}

void _tx_table_matrix(string scalar name, string scalar columns, string scalar keep, string scalar group)
{
    string rowvector c
    real colvector rows
    string colvector eq

    c = tokens(columns)
    rows = selectindex(st_data(., keep))
    st_matrix(name, st_data(rows, c))
    eq = J(length(rows), 1, "")
    if (group != "") eq = _tx_stripe(st_sdata(rows, group))
    st_matrixrowstripe(name, (eq, _tx_stripe(st_sdata(rows, "term"))))
    st_matrixcolstripe(name, (J(cols(c), 1, ""), c'))
}
end
