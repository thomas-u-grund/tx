*! version 0.9.0
* One row per token with its lemma and, with a tagger, its tag; with parse, the word it depends on; with entities(), the people, places and organisations.
program define tx_annotate, rclass
    version 17.0
    syntax [if] [in], TOKens(name) [FRAME(name) NOUNphrases(name) TAGger(string) PARSE ENTities(name) HYPHenate REPLACE]
    if "`parse'" != "" {
        if `"`tagger'"' == "" local tagger english
        if `"`tagger'"' != "english" | "`frame'" == "" {
            display as error "parse reads the tags of tagger(english) and needs frame()"
            exit 198
        }
    }
    if "`entities'" != "" {
        if `"`tagger'"' == "" local tagger english
        if `"`tagger'"' != "english" {
            display as error "entities() reads the tags of tagger(english)"
            exit 198
        }
    }
    if "`hyphenate'" != "" & "`frame'" == "" {
        display as error "hyphenate needs frame()"
        exit 198
    }
    if "`frame'`nounphrases'`entities'" == "" {
        display as error "give frame(), nounphrases() or entities()"
        exit 198
    }
    if "`nounphrases'" != "" & `"`tagger'"' == "" {
        display as error "nounphrases() needs the tags: give tagger()"
        exit 198
    }
    local wanted `frame' `nounphrases' `entities'
    local twice : list dups wanted
    if "`twice'" != "" {
        display as error "frame(), nounphrases() and entities() must be different frames"
        exit 198
    }
    foreach f of local wanted {
        _tx_frame `f', `replace'
    }
    _tx_object `tokens', kind(tokens)
    local path `"`r(path)'"'
    if `"`if'`in'"' != "" {
        tempfile part
        _tx_subset `if' `in', path(`"`path'"') saving(`"`part'"')
        local path `"`part'"'
    }
    local model -
    local parser -
    local recogniser -
    if "`entities'" != "" {
        capture findfile tx_en_names.txnames
        if _rc {
            display as error "the English name recogniser is not installed: type tx install"
            exit 601
        }
        local recogniser `"`r(fn)'"'
    }
    if "`parse'" != "" {
        capture findfile tx_en_ewt.txparser
        if _rc {
            display as error "the English parser is not installed: type tx install"
            exit 601
        }
        local parser `"`r(fn)'"'
    }
    local english
    if `"`tagger'"' == "english" {  // the model of the package txen
        local english english
        capture findfile tx_en_ewt.txtagger
        if _rc {
            display as error "the English tagger is not installed: type tx install"
            exit 601
        }
        local tagger `"`r(fn)'"'
    }
    local tongue
    _tx_language `"`=cond(wordcount(`"`tagger'"') == 1, `"`tagger'"', "none")'"'
    if "`r(code)'" != "" {
        local code `r(code)'
        local tongue `tagger'
        capture findfile tx_`code'.txtagger
        if _rc {
            display as error "the `tongue' tagger is not installed: type tx install, languages(`tongue')"
            exit 601
        }
        local tagger `"`r(fn)'"'
    }
    if `"`tagger'"' != "" {
        confirm file `"`tagger'"'
        local model `"`tagger'"'
        _tx_core, request(describe) args(`"`path'"')
        local o " `r(options)' "
        if !strpos(`"`o'"', " lower=0 ") | !strpos(`"`o'"', " punct=1 ") {
            display as text "note: a tagger reads capitals and punctuation; make the tokens with " ///
                as result "nolower punct"
        }
    }
    local numeric 0
    local id : char _dta[tx_id]
    if "`id'" != "" {
        capture confirm numeric variable `id', exact
        if !_rc local numeric 1
    }
    global TX_ANNOTATE_LANGUAGE `tongue'
    if "`english'" != "" global TX_ANNOTATE_LANGUAGE english
    capture noisily _tx_core, request(annotate) args(`"`path'"' `"`model'"' `"`parser'"' `"`recogniser'"' `=("`hyphenate'" != "")')
    local rc = _rc
    macro drop TX_ANNOTATE_LANGUAGE
    if `rc' exit `rc'
    local n `r(N)'
    local columns `r(columns)'
    local widths `r(widths)'
    local rows `r(rows)'
    tempname result
    _tx_table `result', columns(`columns') widths(`widths') rows(`rows')
    frame `result' {
        if `numeric' quietly destring docid, replace
        if `"`tagger'"' == "" drop tag
    }
    if "`nounphrases'" != "" {
        * adjectives and nouns in a row, ending in a noun (the filter of Justeson and Katz), as long as they go
        tempname phrases
        frame copy `result' `phrases'
        frame `phrases' {
            tempvar kind run last
            generate byte `kind' = cond(inlist(tag, "NOUN", "PROPN"), 2, cond(tag == "ADJ", 1, 0))
            sort docid position
            generate long `run' = sum(`kind' == 0 | docid != docid[_n-1] | sentence != sentence[_n-1] | `kind'[_n-1] == 0)
            quietly drop if `kind' == 0
            * no word left: egen then makes no variable
            if _N quietly egen long `last' = max(cond(`kind' == 2, position, .)) if `kind' == 2, by(`run')
            else quietly generate long `last' = .
            gsort `run' -position
            quietly by `run': replace `last' = `last'[_n-1] if missing(`last')
            quietly keep if !missing(`last')
            sort `run' position
            * made empty first: by does nothing, and so makes no variable, when there is no phrase
            quietly generate strL phrase = ""
            quietly generate strL head = ""
            quietly generate long words = .
            quietly generate long first = .
            mata: _tx_run_join("`run'", "token", "phrase")
            quietly by `run': replace words = _N
            quietly by `run': replace head = token[_N]
            quietly by `run': replace first = position[1]
            quietly by `run': keep if _n == _N
            keep docid sentence first words phrase head
            rename first position
            order docid sentence position words phrase head
            quietly compress
            sort docid position
        }
        frame `phrases': local found = _N
        capture frame drop `nounphrases'
        frame rename `phrases' `nounphrases'
        display as text "frame " as result "`nounphrases'" as text ": " as result `found' as text " noun phrases"
        return scalar N_phrases = `found'
    }
    if "`entities'" != "" {
        * the words from the one that begins a name (B-) to the last that goes on with it (I-)
        tempname found
        frame copy `result' `found'
        frame `found' {
            tempvar run
            sort docid position
            generate long `run' = sum(substr(entity, 1, 2) == "B-")
            * "American" and "British" describe; they are not names of places
            quietly replace entity = "O" if tag == "ADJ" & substr(entity, 1, 2) == "B-" & ///
                !(docid == docid[_n+1] & substr(entity[_n+1], 1, 2) == "I-")
            * a "Bill" that closes a phrase such as "the renters' reform Bill", or follows the title of one, is a draft
            * law and not a person: walk back from it over the words of the phrase to its determiner
            tempvar law open
            sort docid position
            generate byte `law' = 0
            generate byte `open' = ustrregexm(token, "^Bill(['’]s)?$")
            forvalues k = 1/8 {
                quietly replace `open' = 0 if !(docid == docid[_n-`k'] & sentence == sentence[_n-`k'])
                quietly replace `law' = 1 if `open' & (tag[_n-`k'] == "DET" | ///
                    ustrregexm(lower(token[_n-`k']), "^(this|these|those|my|our|your|his|her|its|their)$") | (lower(token[_n-`k']) == "that" & tag[_n-`k'] == "PRON"))
                quietly replace `open' = 0 if `law' | !(inlist(tag[_n-`k'], "NOUN", "PROPN", "ADJ", "VERB", "ADV", "NUM", "PART") | ///
                    inlist(token[_n-`k'], "'", "’", "-", "(", ")") | (tag[_n-`k'] == "CCONJ" & `k' > 1))
            }
            quietly replace `law' = 1 if ustrregexm(token, "^Bill(['’]s)?$") & docid == docid[_n-1] & sentence == sentence[_n-1] & ///
                (token[_n-1] == ")" | (inlist(tag[_n-1], "NOUN", "PROPN", "ADJ") & ustrregexm(token[_n-1], "^\p{Lu}")))
            quietly keep if entity != "O"
            sort `run' position
            quietly generate strL name = ""
            quietly generate long words = .
            quietly generate long first = .
            mata: _tx_run_join("`run'", "token", "name")
            quietly by `run': replace words = _N
            quietly by `run': replace first = position[1]
            quietly by `run': keep if _n == _N
            * the rule above, for a name that is or ends in "Bill" ("Buffalo Bill" and "Bill said" stay)
            quietly drop if `law' & ustrregexm(name, "(^| )Bill(['’]s)?$")
            generate str12 kind = cond(substr(entity, 3, .) == "PER", "person", ///
                cond(substr(entity, 3, .) == "LOC", "place", "organisation"))
            * "Lincoln's" names Lincoln. Some organisations are spelled with the ending (McDonald's): take it off theirs
            * only after an abbreviation (SNP's) or when the rest is also found as the name of an organisation
            tempvar bare alone
            quietly generate strL `bare' = ustrregexra(name, "['’]s?$", "")
            quietly generate byte `alone' = kind == "organisation" & name == `bare'
            sort `bare' `alone'
            quietly by `bare': replace `alone' = `alone'[_N]
            quietly replace name = `bare' if kind != "organisation" | `alone' | ///
                ustrregexm(name, "(^| )(?=[^ ]*\p{Lu}[^ ]*\p{Lu})[\p{Lu}\p{N}&.-]+['’]s?$")
            keep docid sentence first words name kind
            rename first position
            order docid sentence position words name kind
            quietly compress
            sort docid position
        }
        frame `found': local people = _N
        capture frame drop `entities'
        frame rename `found' `entities'
        display as text "frame " as result "`entities'" as text ": " as result `people' as text " names"
        return scalar N_entities = `people'
    }
    if "`frame'" != "" {
        capture frame drop `frame'
        frame rename `result' `frame'
        display as text "frame " as result "`frame'" as text ": " as result `n' as text " tokens"
    }
    return scalar N = `n'
end

version 17.0
mata:
// The words of each run of rows (sorted by run) joined, on the last row of the run. Adding them one row at a time
// keeps every partial phrase, gigabytes for a long text without punctuation.
void _tx_run_join(string scalar run, string scalar word, string scalar into)
{
    real colvector r
    string colvector w
    real scalar i, first

    if (!st_nobs()) return
    r = st_data(., run)
    w = st_sdata(., word)
    first = 1
    for (i = 1; i <= rows(r); i++) {
        if (i < rows(r)) if (r[i + 1] == r[i]) continue
        st_sstore(i, into, invtokens(w[|first \ i|]', " "))
        first = i + 1
    }
}
end
