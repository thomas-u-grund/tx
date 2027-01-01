*! version 0.9.0
* A two-dimensional map of documents, words or anything with a row of numbers.
*   tx map varlist [if] [in], generate(x y)          rows are placed by their values of the variables
*   tx map [if] [in], emb(name) generate(x y)        documents are placed by their embeddings
program define tx_map, rclass
    version 17.0
    syntax [varlist(default=none numeric)] [if] [in], GENerate(namelist min=2 max=2) [EMB(name) METHod(string) ///
        NEIghbors(integer 15) PERPlexity(real 30) MAXITer(integer -999) SEED(integer 1) REPLACE]
    if `maxiter' == -999 local maxiter 1000
    if "`method'" == "" local method umap
    if !inlist("`method'", "umap", "tsne") {
        display as error "method() takes umap or tsne"
        exit 198
    }
    if ("`emb'" != "") == ("`varlist'" != "") {
        display as error "give either a varlist or emb()"
        exit 198
    }
    if `neighbors' < 2 | `perplexity' < 1 | `maxiter' < 10 | `seed' < 0 {
        display as error "neighbors() must be at least 2, perplexity() 1, maxiter() 10 and seed() 0"
        exit 198
    }
    gettoken x y : generate
    local y = strtrim("`y'")
    if "`x'" == "`y'" {
        display as error "generate() needs two different names"
        exit 198
    }
    if "`replace'" == "" confirm new variable `x' `y'
    if "`emb'" != "" {
        _tx_object `emb', kind(emb)
        local path `"`r(path)'"'
        _tx_source `"`path'"'
        local text `r(text)'
        local id `r(id)'
        foreach v in `x' `y' {
            if inlist("`v'", "`text'", "`id'") {
                display as error "generate() would overwrite the text or identifier variable"
                exit 198
            }
        }
        local input `text' `id'
    }
    else {
        local path -
        if `: word count `varlist'' < 2 {
            display as error "a varlist needs at least two variables"
            exit 198
        }
        if `: list x in varlist' | `: list y in varlist' {
            display as error "generate() cannot overwrite a mapped variable"
            exit 198
        }
        local input `varlist'
    }
    marksample touse, novarlist
    tempvar a b
    quietly generate double `a' = .
    quietly generate double `b' = .
    _tx_core `input' `a' `b' if `touse', request(map) ///
        args(`"`path'"' `method' `neighbors' "`perplexity'" `maxiter' `seed' `c(processors)')
    local n = `r(N)'
    if "`method'" == "tsne" local divergence = `r(divergence)'
    foreach pair in "`x' `a' 1" "`y' `b' 2" {
        tokenize `pair'
        _tx_dropvar `1'
        rename `2' `1'
        label variable `1' "`method' map, dimension `3'"
    }
    display as text "placed " as result `n' as text " rows with `method'"
    return scalar N = `n'
    if "`method'" == "tsne" return scalar divergence = `divergence'
end
