*! version 0.9.0
* Tests word vectors on analogy questions, a : b = c : d, as in the question file of word2vec.
*   tx analogy using file, vectors(frame) [detail(name) replace]
program define tx_analogy, rclass
    version 17.0
    syntax using/ , VECtors(name) [DETail(name) REPLACE]
    confirm file `"`using'"'
    confirm frame `vectors'
    _tx_frame `detail', `replace'
    mata: _tx_analogy(st_local("using"), "`vectors'", "`detail'")
    display as text "questions: " as result `asked' as text "   with a word the vectors do not have: " as result `skipped'
    if `asked' display as text "right: " as result `right' as text "   accuracy: " as result %5.3f `right' / `asked'
    return scalar N_questions = `asked'
    return scalar skipped = `skipped'
    return scalar correct = `right'
    if `asked' return scalar accuracy = `right' / `asked'
end

version 17.0
mata:
void _tx_analogy(string scalar path, string scalar frame, string scalar detail)
{
    string colvector words, lines, names
    string rowvector w, vars, section
    real matrix V
    real colvector length, sim, asked_by, right_by
    real rowvector q
    transmorphic A
    real scalar i, j, k, best, asked, right, skipped, s
    real rowvector at
    string scalar here

    here = st_framecurrent()
    st_framecurrent(frame)
    words = st_sdata(., "word")
    vars = J(1, 0, "")
    k = 1
    while (_st_varindex("v" + strofreal(k)) < .) vars = vars, "v" + strofreal(k++)
    V = st_data(., vars)
    st_framecurrent(here)
    length = sqrt(rowsum(V :* V))
    length = length :+ (length :== 0)
    V = V :/ length
    A = asarray_create()
    for (i = 1; i <= rows(words); i++) asarray(A, words[i], i)

    lines = cat(path)
    names = J(0, 1, "")
    asked_by = right_by = J(0, 1, 0)
    asked = right = skipped = s = 0
    for (i = 1; i <= rows(lines); i++) {
        w = tokens(strlower(lines[i]))
        if (cols(w) == 0) continue
        if (w[1] == ":") {
            names = names \ (cols(w) > 1 ? w[2] : "")
            asked_by = asked_by \ 0
            right_by = right_by \ 0
            s = rows(names)
            continue
        }
        if (cols(w) != 4) _error(3498, "line " + strofreal(i) + " does not have four words")
        if (!s) {
            names = "all"
            asked_by = right_by = 0
            s = 1
        }
        at = J(1, 4, 0)
        for (j = 1; j <= 4; j++) if (asarray_contains(A, w[j])) at[j] = asarray(A, w[j])
        if (min(at) == 0) {
            skipped++
            continue
        }
        q = V[at[2], .] - V[at[1], .] + V[at[3], .]
        sim = V * q'
        for (j = 1; j <= 3; j++) sim[at[j]] = mindouble()
        best = 1
        for (j = 2; j <= rows(sim); j++) if (sim[j] > sim[best]) best = j
        asked++
        asked_by[s] = asked_by[s] + 1
        if (best == at[4]) {
            right++
            right_by[s] = right_by[s] + 1
        }
    }
    st_local("asked", strofreal(asked, "%18.0g"))
    st_local("right", strofreal(right, "%18.0g"))
    st_local("skipped", strofreal(skipped, "%18.0g"))
    if (detail != "" & rows(names)) {
        if (st_frameexists(detail)) st_framedrop(detail)
        st_framecreate(detail)
        st_framecurrent(detail)
        (void) st_addvar(("str80", "double", "double"), ("section", "questions", "correct"))
        st_addobs(rows(names))
        st_sstore(., "section", names)
        st_store(., ("questions", "correct"), (asked_by, right_by))
        st_framecurrent(here)
    }
}
end
