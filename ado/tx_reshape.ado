*! version 0.9.0
* One observation per sentence, paragraph or chunk, in a new frame.
*   tx reshape [textvar] [if] [in], unit(sentence|paragraph|chunk) frame(name) [size(#) overlap(#) replace]
*   tx reshape [textvar] [if] [in], by(varlist) frame(name) [replace]         one observation per group
program define tx_reshape, rclass
    version 17.0
    syntax [varlist(default=none max=1)] [if] [in], FRAME(name) [UNIT(string) BY(varlist) SIZE(integer 0) OVERlap(integer 0) REPLACE]
    if ("`unit'" != "") == ("`by'" != "") {
        display as error "give either unit(), to split, or by(), to join"
        exit 198
    }
    if "`by'" != "" {
        if `size' != 0 | `overlap' != 0 {
            display as error "size() and overlap() belong to unit(chunk)"
            exit 198
        }
        _tx_frame `frame', `replace'
        if "`frame'" == c(frame) {
            display as error "frame() must name another frame"
            exit 198
        }
        _tx_data, text(`varlist')
        local text `r(text)'
        if `: list text in by' {
            display as error "by() cannot contain the text variable"
            exit 198
        }
        foreach v in unit n_docs {
            if `: list v in by' | "`text'" == "`v'" {
                display as error "a variable named `v' cannot be used here"
                exit 110
            }
        }
        marksample touse, novarlist
        markout `touse' `by', strok
        quietly replace `touse' = 0 if `text' == ""
        quietly count if `touse'
        local docs = r(N)
        if !`docs' {
            display as error "no text to join"
            exit 2000
        }
        tempname result
        frame put `by' `text' if `touse', into(`result')
        frame `result' {
            tempvar row
            quietly generate double `row' = _n
            sort `by' `row'
            quietly by `by': generate long n_docs = _N
            tempvar last
            quietly by `by': generate byte `last' = _n == _N
            * joined in one step per group: growing the text row by row takes memory with the square of the group size
            mata: _tx_join("`text'", "`last'")
            drop `last'
            sort `by'
            quietly generate unit = strofreal(_n, "%18.0g")
            drop `row'
            order unit `by' n_docs `text'
            char _dta[tx_text] `text'
            char _dta[tx_id] unit
            local n = _N
        }
        capture frame drop `frame'
        frame rename `result' `frame'
        display as text "frame " as result "`frame'" as text ": " as result `n' as text " groups from " ///
            as result `docs' as text " documents (text in `text', identified by unit)"
        return scalar N = `n'
        return scalar N_docs = `docs'
        exit
    }
    local units sentence paragraph chunk
    local code : list posof "`unit'" in units
    if !`code' {
        display as error "unit() takes sentence, paragraph or chunk"
        exit 198
    }
    local --code
    if "`unit'" == "chunk" {
        if `size' < 1 | `overlap' < 0 | `overlap' >= `size' {
            display as error "unit(chunk) needs size() of at least 1 word, and overlap() below it"
            exit 198
        }
    }
    else if `size' != 0 | `overlap' != 0 {
        display as error "size() and overlap() belong to unit(chunk)"
        exit 198
    }
    _tx_frame `frame', `replace'
    if "`frame'" == c(frame) {
        display as error "frame() must name another frame"
        exit 198
    }
    _tx_data, text(`varlist')
    local text `r(text)'
    local id `r(id)'
    foreach v in part unit {
        capture confirm new variable `v'
        if _rc {
            display as error "the data already have a variable named `v'"
            exit 110
        }
    }
    marksample touse, novarlist

    tempvar parts
    quietly generate double `parts' = 0
    _tx_core `text' `parts' if `touse', request(split) args(`code' `size' `overlap')
    local n = `r(N_parts)'
    if !`n' {
        display as error "no text to split"
        exit 2000
    }
    local columns `r(columns)'
    local widths `r(widths)'
    tempname where result
    _tx_table `where', columns(`columns') widths(`widths') rows(`n')

    * the observations with text, each repeated once per part; the ranges are in the same order
    quietly count if `touse' & `parts' > 0
    local docs = r(N)
    frame put * if `touse' & `parts' > 0, into(`result')
    frame `result' {
        tempvar row start length
        quietly generate double `row' = _n
        quietly expand `parts'
        sort `row', stable
        quietly by `row': generate long part = _n
        quietly generate double `start' = .
        quietly generate double `length' = .
        mata: st_store(., ("`start'", "`length'"), _tx_get("`where'"))
        quietly replace `text' = substr(`text', `start', `length')
        capture confirm numeric variable `id'
        if !_rc quietly generate unit = strofreal(`id', "%18.0g") + "." + strofreal(part)
        else quietly generate unit = `id' + "." + strofreal(part)
        drop `row' `start' `length' `parts'
        order `id' part unit
        char _dta[tx_text] `text'
        char _dta[tx_id] unit
    }
    capture frame drop `frame'
    frame rename `result' `frame'

    display as text "frame " as result "`frame'" as text ": " as result `n' as text " `unit's from " ///
        as result `docs' as text " documents (text in `text', identified by unit)"
    return scalar N = `n'
    return scalar N_docs = `docs'
end

version 17.0
mata:
// The texts of each run of rows that ends where last is 1, with an empty line between them; only those rows stay.
void _tx_join(string scalar text, string scalar last)
{
    string colvector x, joined
    real colvector at
    real scalar i, from

    at = selectindex(st_data(., last) :== 1)
    x = st_sdata(., text)
    joined = J(rows(at), 1, "")
    from = 1
    for (i = 1; i <= rows(at); i++) {
        joined[i] = invtokens(x[|from \ at[i]|]', char((10, 10)))
        from = at[i] + 1
    }
    x = J(0, 1, "")
    stata("quietly keep if " + last)
    stata("quietly recast strL " + text)
    st_sstore(., text, joined)
}

real matrix _tx_get(string scalar frame)
{
    string scalar here
    real matrix x
    here = st_framecurrent()
    st_framecurrent(frame)
    x = st_data(., ("start", "length"))
    st_framecurrent(here)
    return(x)
}
end
