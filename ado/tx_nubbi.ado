*! version 0.9.0
* Nubbi: what entities are about, and what the relations between them are about, from text naming one or two.
*   tx nubbi [if] [in], dtm(name) entities(var var) k(#) frame(name) pairs(name) [kpair(#) options]
program define tx_nubbi, rclass
    version 17.0
    syntax [if] [in], DTM(name) ENTities(varlist min=2 max=2) K(integer) FRAME(name) PAIRs(name) [REPLACE ///
        KPair(integer 0) MAXITer(integer 1000) ALpha(real 0.1) ETA(real 0.01) XI(real 1) SEED(integer 1)]
    if !`kpair' local kpair `k'
    if `k' < 2 | `k' > 500 | `kpair' < 2 | `kpair' > 500 | `maxiter' < 20 | `alpha' <= 0 | `eta' <= 0 | `xi' <= 0 | `seed' < 0 {
        display as error "k() and kpair() must be 2 to 500, maxiter() at least 20, alpha(), eta() and xi() positive"
        exit 198
    }
    if "`frame'" == "`pairs'" {
        display as error "frame() and pairs() need two names"
        exit 198
    }
    _tx_frame `frame', `replace'
    _tx_frame `pairs', `replace'
    _tx_object `dtm', kind(dtm)
    local path `"`r(path)'"'
    _tx_source `"`path'"'
    local text `r(text)'
    local id `r(id)'
    marksample touse, novarlist
    _tx_core `text' `id' `entities' if `touse', request(nubbi) ///
        args(`"`path'"' `k' `kpair' `maxiter' "`alpha'" "`eta'" "`xi'" `seed')
    local n = `r(N)'
    local terms = `r(N_terms)'
    local nentities = `r(N_entities)'
    local npairs = `r(N_pairs)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    forvalues t = 1/`k' {
        local words`t' `"`r(words_`t')'"'
    }
    forvalues t = 1/`kpair' {
        local relation`t' `"`r(relation_`t')'"'
    }
    tempname first second
    _tx_table `first', columns(`columns') widths(`widths') rows(`rows')
    _tx_core, request(nubbipairs)
    local columns `r(columns)'
    local widths `r(widths)'
    local rows = `r(rows)'
    _tx_table `second', columns(`columns') widths(`widths') rows(`rows')
    frame `first' {
        forvalues t = 1/`k' {
            label variable topic`t' `"`words`t''"'
        }
    }
    frame `second' {
        forvalues t = 1/`kpair' {
            label variable relation`t' `"`relation`t''"'
        }
    }
    capture frame drop `frame'
    frame rename `first' `frame'
    capture frame drop `pairs'
    frame rename `second' `pairs'
    display as text "documents: " as result `n' as text "   words: " as result `terms' as text "   entities: " as result `nentities' as text "   pairs: " as result `npairs'
    display as text _newline "  topics of entities"
    forvalues t = 1/`k' {
        display as result %7.0f `t' `"  `words`t''"'
        return local words_`t' `"`words`t''"'
    }
    display as text _newline "  topics of relations"
    forvalues t = 1/`kpair' {
        display as result %7.0f `t' `"  `relation`t''"'
        return local relation_`t' `"`relation`t''"'
    }
    return scalar N = `n'
    return scalar N_terms = `terms'
    return scalar N_entities = `nentities'
    return scalar N_pairs = `npairs'
end
