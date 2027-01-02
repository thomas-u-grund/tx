*! version 0.9.0
* Language exercises made from a text: cloze, C-test and jumbled words.
program define tx_exercise, rclass
    version 17.0
    syntax [varname(string default=none)] [if] [in], GENerate(name) [TYPE(string) EVery(integer 0) OFFset(integer 0) ///
        KEY(name) GAP(string) SEED(integer 1) REPLACE]
    if "`type'" == "" local type cloze
    if !inlist("`type'", "cloze", "ctest", "jumble") {
        display as error "type() takes cloze, ctest or jumble"
        exit 198
    }
    if "`varlist'" == "" {
        local varlist : char _dta[tx_text]
        if "`varlist'" == "" {
            display as error "name the text variable, or say which it is with tx set"
            exit 459
        }
        confirm string variable `varlist'
    }
    if `every' == 0 local every = cond("`type'" == "cloze", 5, cond("`type'" == "ctest", 2, 1))
    if `every' < 1 | `offset' < 0 {
        display as error "every() must be at least 1 and offset() at least 0"
        exit 198
    }
    if "`key'" != "" & "`type'" == "jumble" {
        display as error "key() goes with cloze and ctest"
        exit 198
    }
    if "`type'" == "jumble" & `offset' {
        display as error "offset() goes with cloze and ctest"
        exit 198
    }
    if "`key'" == "`generate'" {
        display as error "generate() and key() need different names"
        exit 198
    }
    if "`type'" != "cloze" & `"`macval(gap)'"' != "" {
        display as error "gap() goes with cloze"
        exit 198
    }
    if `"`macval(gap)'"' == "" local gap "_______"
    foreach new in `generate' `key' {
        if "`new'" == "`varlist'" {
            display as error "the new variable may not be the text itself"
            exit 198
        }
        if "`replace'" == "" confirm new variable `new'
        if "`new'" == "`: char _dta[tx_id]'" {
            display as error "generate() and key() would overwrite the variable that identifies the documents"
            exit 198
        }
    }
    marksample touse, novarlist
    foreach new in `generate' `key' {
        _tx_dropvar `new'
        quietly generate strL `new' = ""
    }
    local rngstate = c(rngstate)
    set seed `seed'
    mata: _tx_exercise()
    set rngstate `rngstate'
    display as text "(`gaps' " cond("`type'" == "jumble", "words jumbled)", "gaps)")
    return scalar N_gaps = `gaps'
end

version 17.0
mata:

// The letters of a word in random order, the first and the last staying where they are.
string scalar _tx_jumble(string scalar w)
{
    string rowvector letter
    real scalar n, i, j, tries
    string scalar t, out

    n = ustrlen(w)
    // a "word" of thousands of letters is not one; taking it apart letter by letter takes hours
    if (n < 4 | n > 100) return(w)
    letter = J(1, n, "")
    for (i = 1; i <= n; i++) letter[i] = usubstr(w, i, 1)
    for (tries = 1; tries <= 20; tries++) {
        for (i = n - 1; i > 2; i--) {
            j = 1 + ceil(runiform(1, 1) * (i - 1))
            t = letter[i]
            letter[i] = letter[j]
            letter[j] = t
        }
        out = ""
        for (i = 1; i <= n; i++) out = out + letter[i]
        if (out != w) return(out)
    }
    return(w)
}

// Gaps in one text. The first and the last sentence of a cloze test or C-test stay whole when there are more than two,
// so that the reader has a frame; words are counted from the second sentence on.
string scalar _tx_gaps(string scalar text, string scalar type, real scalar every, real scalar offset,
    string scalar gap, string scalar answers, real scalar gaps)
{
    string rowvector parts, out, keys
    string scalar before, word, tail, ends, last
    real scalar sentences, sentence, counted, n, keep, chosen, k, q

    // the text is split once: taking word after word off the front copies the rest each time, which takes hours
    // for a long document
    // no sentence ends with the full stop of Mr., Dr. and the like
    // A match starts only where a run of stops starts, and takes it whole: otherwise a long run of dots is
    // gone through once from every dot, which takes hours
    ends = "(?<!\b(?:Mr|Mrs|Ms|Dr|Prof|St))(?<![.!?])[.!?]++[\x22'’”)\]]*+\s"
    parts = ustrsplit(text, ends + "+")
    sentences = cols(parts) - 1
    if (cols(parts)) sentences = sentences + (ustrtrim(parts[cols(parts)]) != "")

    // each part after the first is a word, char(2) and what follows it
    parts = ustrsplit(ustrregexra(subinstr(subinstr(text, char(1), ""), char(2), ""), "(?<![\p{L}\p{N}])\p{L}+(?:['’\-]\p{L}+)*",
        char(1) + char(36) + "0" + char(2)), char(1))
    if (!cols(parts)) return(text)
    out = J(1, cols(parts), "")
    keys = J(1, cols(parts), "")
    out[1] = tail = parts[1]
    sentence = 1
    counted = 0
    last = ""
    for (k = 2; k <= cols(parts); k++) {
        before = tail
        q = strpos(parts[k], char(2))
        word = substr(parts[k], 1, q - 1)
        tail = substr(parts[k], q + 1, .)
        if (ustrregexm(last + before, ends)) sentence++
        last = word
        if (type == "jumble") {
            counted++
            if (mod(counted, every) == 0 & ustrlen(word) >= 4) {
                word = _tx_jumble(word)
                gaps++
            }
            out[k] = word + tail
            continue
        }
        chosen = 0
        if (sentences <= 2 | (sentence > 1 & sentence < sentences)) {
            // words of one letter are not counted in a C-test
            if (type == "cloze" | ustrlen(word) > 1) {
                counted++
                chosen = counted > offset & mod(counted - offset, every) == 0
            }
        }
        if (chosen) {
            gaps++
            n = ustrlen(word)
            // a C-test deletes the second half, the larger one if the word has an odd number of letters
            keep = type == "ctest" ? floor(n / 2) : 0
            keys[gaps] = strofreal(gaps) + " " + word
            word = usubstr(word, 1, keep) + (type == "ctest" ? (n - keep) * "_" : gap)
        }
        out[k] = word + tail
    }
    answers = gaps & type != "jumble" ? invtokens(keys[|1 \ gaps|], "; ") : ""
    return(invtokens(out, ""))
}

void _tx_exercise()
{
    string scalar text, out, answers, type, key
    real scalar i, every, offset, gaps, total, first

    type = st_local("type")
    every = strtoreal(st_local("every"))
    offset = strtoreal(st_local("offset"))
    key = st_local("key")
    total = 0
    for (i = 1; i <= st_nobs(); i++) {
        if (!_st_data(i, st_varindex(st_local("touse")))) continue
        text = _st_sdata(i, st_varindex(st_local("varlist")))
        gaps = 0
        answers = ""
        out = _tx_gaps(text, type, every, offset, st_local("gap"), answers, gaps)
        st_sstore(i, st_local("generate"), out)
        if (key != "") st_sstore(i, key, answers)
        total = total + gaps
    }
    st_local("gaps", strofreal(total, "%18.0g"))
}

end
