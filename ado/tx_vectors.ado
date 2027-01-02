*! version 0.9.0
* Word vectors from the words that appear together.
*   tx vectors, tokens(name) frame(name) [method(ppmi|glove|cbow|skipgram|dm|dbow) dim(#) window(#) mincount(#)
*       maxiter(#) negative(#) rate(#) sample(#) docvectors(stub) map seed(#) replace]
program define tx_vectors, rclass
    version 17.0
    syntax [if] [in], TOKens(name) FRAME(name) [DIM(integer 100) Window(integer -1) MINCount(integer -1) MAP SEED(integer 1) REPLACE ///
        METHod(string) MAXITer(integer -1) NEGative(integer 5) RATE(real .05) SAMPle(real .001) ///
        DOCVectors(name)]
    if "`method'" == "" local method ppmi
    if !inlist("`method'", "ppmi", "glove", "cbow", "skipgram", "dm", "dbow") {
        display as error "method() is ppmi, glove, cbow, skipgram, dm or dbow"
        exit 198
    }
    local net = inlist("`method'", "cbow", "skipgram", "dm", "dbow")
    if !`net' & (`negative' != 5 | `rate' != .05 | `sample' != .001) {
        display as error "negative(), rate() and sample() belong to method(cbow), skipgram, dm and dbow"
        exit 198
    }
    if "`docvectors'" != "" & !inlist("`method'", "dm", "dbow") {
        display as error "docvectors() belongs to method(dm) and method(dbow)"
        exit 198
    }
    if `negative' < 1 | `rate' <= 0 | `sample' < 0 {
        display as error "negative() and rate() must be positive, sample() not negative"
        exit 198
    }
    if `window' == -1 local window = cond(inlist("`method'", "cbow", "dm"), 5, cond(`net', 10, 8))
    if `mincount' == -1 local mincount = cond("`method'" == "ppmi", 20, 5)
    if `maxiter' == -1 local maxiter = cond(`net', 5, 25)
    if `maxiter' < 1 {
        display as error "maxiter() must be positive"
        exit 198
    }
    if `dim' < 1 | `dim' > 1000 | `window' < 2 | `window' > 100 | `mincount' < 0 | `seed' < 0 {
        display as error "dim() must be 1 to 1000, window() 2 to 100, mincount() and seed() not negative"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    if `"`if'`in'"' != "" {
        tempfile part
        _tx_subset `if' `in', path(`"`path'"') saving(`"`part'"')
        local path `"`part'"'
    }
    local map = "`map'" != ""
    local data
    local new
    if "`docvectors'" != "" {
        _tx_source `"`path'"'
        local data `r(text)' `r(id)'
        forvalues j = 1/`dim' {
            if "`replace'" == "" confirm new variable `docvectors'`j'
            tempvar v`j'
            quietly generate double `v`j'' = .
            local new `new' `v`j''
        }
    }
    _tx_core `data' `new', request(wordvec) args(`"`path'"' `window' `mincount' `dim' `map' `seed' `c(processors)' ///
        `method' `maxiter' `negative' "`rate'" "`sample'")
    local words = `r(N_words)'
    local pairs = `r(N_pairs)'
    local used = `r(dim)'
    local columns `r(columns)'
    local widths `r(widths)'
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`words')
    capture frame drop `frame'
    frame rename `result' `frame'
    if "`docvectors'" != "" {
        forvalues j = 1/`dim' {
            _tx_dropvar `docvectors'`j'
            rename `v`j'' `docvectors'`j'
            label variable `docvectors'`j' "document vector, dimension `j' (`method')"
        }
    }
    display as text "frame " as result "`frame'" as text ": " as result `words' as text " words, " ///
        as result `used' as text " dimensions"
    return scalar N_words = `words'
    return scalar N_pairs = `pairs'
    return scalar N_dim = `used'
end
