*! version 0.9.0
* Distances between strings, character by character.
*   tx strdist var1 var2 [if] [in], generate(newvar)        within observations
*   tx strdist var [if] [in], to("string") generate(newvar)
*   tx strdist var [if] [in], frame(name) match(var) generate(newvar)   the nearest entry of another frame
program define tx_strdist, rclass
    version 17.0
    syntax varlist(string min=1 max=2) [if] [in], GENerate(name) [METHod(string) TO(string) FRAME(name) MATCH(name) ///
        Q(integer -9) P(real -9) SIMilarity LOWer IDvar(name) REPLACE]
    if "`method'" == "" local method jw
    local methods lv osa dl hamming lcs qgram cosine jaccard jw soundex
    if !`: list method in methods' {
        display as error "method() is one of `methods'"
        exit 198
    }
    if `q' != -9 & !inlist("`method'", "qgram", "cosine", "jaccard") {
        display as error "q() goes with method(qgram), cosine and jaccard"
        exit 198
    }
    if `p' != -9 & "`method'" != "jw" {
        display as error "p() goes with method(jw)"
        exit 198
    }
    if `q' == -9 local q 2
    if `p' == -9 local p .1
    if `q' < 1 | `p' < 0 | `p' > .25 {
        display as error "q() must be at least 1 and p() between 0 and 0.25"
        exit 198
    }
    local two = `: word count `varlist'' == 2
    local fixed = `"`macval(to)'"' != ""
    local listed = "`frame'`match'" != ""
    if `two' + `fixed' + `listed' != 1 {
        display as error "give two variables, or one variable with to(), or one with frame() and match()"
        exit 198
    }
    if `listed' & ("`frame'" == "" | "`match'" == "") {
        display as error "frame() and match() go together"
        exit 198
    }
    local index
    if `listed' local index `generate'_match
    foreach v in `generate' `index' {
        if "`replace'" == "" confirm new variable `v'
        if "`v'" == "`: char _dta[tx_id]'" | "`v'" == "`idvar'" {
            display as error "generate() would overwrite the variable that identifies the documents"
            exit 198
        }
        if `: list v in varlist' {
            display as error "generate() would overwrite a variable that is compared"
            exit 198
        }
    }
    marksample touse, novarlist
    local compared `varlist'
    local wanted : copy local to
    if "`lower'" != "" {
        local compared
        foreach v of local varlist {
            tempvar low
            quietly generate strL `low' = ustrlower(`v') if `touse'
            local compared `compared' `low'
        }
        local wanted = ustrlower(`"`macval(wanted)'"')
    }
    local path -
    if `listed' {
        tempfile entries
        frame `frame': confirm string variable `match'
        frame `frame': mata: _tx_lines("`match'", st_local("entries"), `=("`lower'" != "")')
        local path `"`entries'"'
    }
    tempvar d at
    quietly generate double `d' = .
    local out `d'
    if `listed' {
        quietly generate double `at' = .
        local out `d' `at'
    }
    global TX_ARG : copy local wanted
    capture noisily _tx_core `compared' `out' if `touse', request(strdist) ///
        args(`method' `q' `p' `=("`similarity'" != "")' `"`path'"' `fixed')
    local failed = _rc
    macro drop TX_ARG
    if `failed' exit `failed'
    local n = `r(N)'
    local mean = `r(mean)'

    local what = cond("`similarity'" != "", "similarity", "distance")
    _tx_dropvar `generate'
    rename `d' `generate'
    quietly compress `generate'
    label variable `generate' "`method' `what'"
    if `listed' {
        _tx_dropvar `index'
        quietly generate strL `index' = _frval(`frame', `match', `at') if `at' < .
        quietly compress `index'
        label variable `index' "nearest entry of `match' in frame `frame'"
    }
    display as text "compared: " as result `n' as text "   mean `what': " as result %9.4f `mean'
    return scalar N = `n'
    return scalar mean = `mean'
end

version 17.0
mata:
// one entry on a line; line breaks within an entry become blanks
void _tx_lines(string scalar variable, string scalar path, real scalar lower)
{
    string colvector s
    real scalar h, i

    s = st_sdata(., variable)
    if (lower) s = ustrlower(s)
    s = subinstr(subinstr(s, char(13), " "), char(10), " ")
    h = fopen(path, "w")
    // the plugin reads this file: end lines with LF only (fput writes CR LF on Windows)
    for (i = 1; i <= rows(s); i++) fwrite(h, s[i] + char(10))
    fclose(h)
}
end
