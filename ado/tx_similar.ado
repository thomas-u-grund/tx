*! version 0.9.0
* The words whose vectors are closest to that of a word, or of a sum and difference of words.
*   tx similar word [+ word | - word ...], vectors(name) [top(#) dot mincount(#)]
*   tx similar word, dtm(name) [top(#)]          by correlation of counts across documents
program define tx_similar, rclass
    version 17.0
    syntax anything(name=query id="word") [, VECtors(name) DTM(name) TOP(integer 10) DOT MINCount(integer 0)]
    if ("`vectors'" != "") == ("`dtm'" != "") {
        display as error "give either vectors() with word vectors or dtm()"
        exit 198
    }
    if `top' < 1 {
        display as error "top() must be positive"
        exit 198
    }
    if `mincount' < 0 | (`mincount' & "`dtm'" != "") {
        display as error "mincount() goes with word vectors and must not be negative"
        exit 198
    }
    if "`dtm'" != "" {
        local word : word 1 of `query'
        if `: word count `query'' != 1 | "`dot'" != "" {
            display as error "with dtm() give one word; dot and sums of words need word vectors"
            exit 198
        }
        _tx_object `dtm', kind(dtm)
        local path `"`r(path)'"'
        global TX_ARG : copy local word
        capture noisily _tx_core, request(correlate) args(`"`path'"')
        local rc = _rc
        macro drop TX_ARG
        if `rc' exit `rc'
        local n = `r(N_terms)'
        if !`n' {
            display as error "no other term varies across documents"
            exit 2000
        }
        local columns `r(columns)'
        local widths `r(widths)'
        tempname result S
        _tx_table `result', columns(`columns') widths(`widths') rows(`n')
        local k = min(`top', `n')
        display _n as text "Most correlated with " as result `"`word'"' _n
        local found
        frame `result' {
            forvalues i = 1/`k' {
                local w = term[`i']
                if `i' == 1 local found `"`"`w'"'"'
                else local found `"`found' `"`w'"'"'
                display as text %24s `"`w'"' "  " as result %9.4f correlation[`i']
            }
            mkmat correlation in 1/`k', matrix(`S')
        }
        return matrix similarity = `S'
        return local words `"`found'"'
        exit
    }
    confirm frame `vectors'
    local sign 1
    local words
    local signs
    foreach w of local query {
        if `"`w'"' == "+" local sign 1
        else if `"`w'"' == "-" local sign -1
        else {
            local words `"`words' "`w'""'
            local signs `signs' `sign'
            local sign 1
        }
    }
    tempname R
    frame `vectors' {
        capture confirm string variable word
        capture confirm numeric variable v1
        if _rc {
            display as error "frame `vectors' does not hold word vectors"
            exit 459
        }
        local v 1
        while 1 {
            capture confirm numeric variable v`=`v'+1'
            if _rc continue, break
            local ++v
        }
        if `mincount' {
            capture confirm numeric variable count, exact
            if _rc {
                display as error "mincount() needs the variable count in frame `vectors', as tx vectors makes it"
                exit 111
            }
        }
        mata: _tx_similar(`v', `top', "`dot'" != "", `mincount')
    }
    if "`missing'" != "" {
        display as error `"not among the words: `missing'"'
        exit 111
    }
    matrix `R' = r(similarity)
    local found `"`r(words)'"'
    local n = rowsof(`R')
    display _n as text "Closest to " as result `"`query'"' _n
    forvalues i = 1/`n' {
        local w : word `i' of `found'
        display as text %24s `"`w'"' "  " as result %9.4f `R'[`i', 1]
    }
    return matrix similarity = `R'
    return local words `"`found'"'
end

version 17.0
mata:
void _tx_similar(real scalar dim, real scalar top, real scalar dot, real scalar mincount)
{
    real matrix V
    real colvector s, o, row, use
    real rowvector q
    string colvector word
    string rowvector asked
    real rowvector signs
    real scalar i, n, k
    string scalar missing, found

    word = st_sdata(., "word")
    V = st_data(., "v" :+ strofreal(1..dim))
    asked = tokens(st_local("words"))
    signs = strtoreal(tokens(st_local("signs")))
    q = J(1, dim, 0)
    use = J(rows(word), 1, 1)
    missing = ""
    for (i = 1; i <= cols(asked); i++) {
        row = selectindex(word :== asked[i])
        // as typed first, then lower-cased, as tx compose and tx analogy do
        if (!length(row)) row = selectindex(word :== ustrlower(asked[i]))
        if (!length(row)) {
            missing = missing + " " + asked[i]
            continue
        }
        if (dot | cols(asked) == 1) q = q + signs[i] * V[row[1], .]
        else q = q + signs[i] * V[row[1], .] / sqrt(V[row[1], .] * V[row[1], .]')
        if (cols(asked) > 1) use[row[1]] = 0
    }
    st_local("missing", strtrim(missing))
    if (missing != "") return
    if (mincount) {
        // words that occur less often are not listed; a single word asked for stays
        use = use :& (st_data(., "count") :>= mincount)
        if (cols(asked) == 1) use[row[1]] = 1
    }
    s = V * q'
    if (!dot) s = s :/ (sqrt(rowsum(V :^ 2)) * sqrt(q * q'))
    n = sum(use)
    o = order((-editmissing(s, -1e300), (1..rows(word))'), (1, 2))
    o = select(o, use[o])
    k = min((top, n))
    found = ""
    for (i = 1; i <= k; i++) found = found + " " + char(96) + char(34) + word[o[i]] + char(34) + char(39)
    st_rclear()
    st_matrix("r(similarity)", s[o[|1 \ k|]])
    st_global("r(words)", strtrim(found))
}
end
