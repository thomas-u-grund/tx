*! version 0.9.0
* Word vectors put together: phrases, how plausible they are, neighbourhood density, one-way similarity.
*   tx compose word [word ...], vectors(frame) [method(name) options]
*   tx compose word word, vectors(frame) asymmetric [threshold(#)]
*   tx compose "question", vectors(frame) choices("answer" "answer" ...)
program define tx_compose, rclass
    version 17.0
    syntax anything(name=query id="words"), VECtors(name) [METHod(string) Weights(numlist min=2 max=3) LAMbda(real -9) ///
        ACTivate(integer -9) K(integer -9) TOP(integer 10) Zscore(real 0) WITH(string) ASYMmetric THREShold(real 0) ///
        CHOices(string asis) FRAME(name) REPLACE]
    if "`method'" == "" local method add
    local methods add weighted multiply combined dilation convolution predication
    if !`: list method in methods' {
        display as error "method() is one of: `methods'"
        exit 198
    }
    if `lambda' != -9 & "`method'" != "dilation" {
        display as error "lambda() goes with method(dilation)"
        exit 198
    }
    if (`activate' != -9 | `k' != -9) & "`method'" != "predication" {
        display as error "activate() and k() go with method(predication)"
        exit 198
    }
    if `lambda' == -9 local lambda 2
    if `activate' == -9 local activate 20
    if `k' == -9 local k 3
    if `activate' < 1 | `k' < 0 | `k' > `activate' | `top' < 1 | `zscore' < 0 {
        display as error "activate() and top() positive, k() from 0 to activate(), zscore() not negative"
        exit 198
    }
    local a 1
    local b 1
    local c 1
    if "`weights'" != "" {
        if !inlist("`method'", "weighted", "combined") {
            display as error "weights() goes with method(weighted) or method(combined)"
            exit 198
        }
        local a : word 1 of `weights'
        local b : word 2 of `weights'
        if `: word count `weights'' == 3 local c : word 3 of `weights'
    }
    local words = lower(strtrim(subinstr(`"`query'"', char(34), " ", .)))
    local words : list retokenize words
    local n : word count `words'
    if "`asymmetric'" != "" & `n' != 2 {
        display as error "asymmetric compares two words"
        exit 198
    }
    if inlist("`method'", "weighted", "combined", "dilation", "predication") & `n' != 2 & "`asymmetric'" == "" & `"`choices'"' == "" {
        display as error "method(`method') puts two words together"
        exit 198
    }
    if "`frame'" != "" _tx_frame `frame', `replace'
    confirm frame `vectors'
    local missing
    frame `vectors' {
        capture confirm string variable word
        local bad = _rc
        capture confirm numeric variable v1
        if `bad' | _rc {
            display as error "frame `vectors' does not hold word vectors"
            exit 459
        }
        local dim 1
        while 1 {
            capture confirm numeric variable v`=`dim'+1'
            if _rc continue, break
            local ++dim
        }
        mata: _tx_compose()
    }
    if "`missing'" != "" {
        display as error `"not among the words: `missing'"'
        exit 111
    }
    if `"`choices'"' != "" {
        display _n as text "Closest to " as result `"`words'"' _n
        local i 0
        foreach choice of local choices {
            local ++i
            display as text %40s `"`choice'"' "  " as result %9.4f `score`i''
            return scalar similarity_`i' = `score`i''
        }
        return local best `"`best'"'
        exit
    }
    if "`asymmetric'" != "" {
        * words with an apostrophe: take each into a macro of its own before quoting it
        local one : word 1 of `words'
        local two : word 2 of `words'
        display _n as text "how far " as result `"`one'"' as text " lies within " as result `"`two'"' _n
        foreach m in cosine weedsprec cosweeds clarkede invcl kintsch {
            display as text %14s "`m'" "  " as result %9.4f `s_`m''
            return scalar `m' = `s_`m''
        }
        exit
    }
    display _n as text "words: " as result `"`words'"' as text cond(`n' > 1, "   put together by `method'", "")
    if "`method'" == "predication" & `n' == 2 display as text "neighbours taken along: " as result `"`taken'"'
    display as text "length " as result %9.4f `length' as text "   density " as result %9.4f `density' ///
        as text "   entropy " as result %9.4f `entropy'
    if "`with'" != "" display as text "closeness to " as result "`with'" as text ": " as result %9.4f `proximity'
    if `zscore' display as text "neighbours above z = `zscore': " as result `size'
    local found : word count `near'
    display _n as text "closest words" _n
    forvalues i = 1/`found' {
        local w : word `i' of `near'
        display as text %24s `"`w'"' "  " as result %9.4f `near_s'[`i', 1]
    }
    if "`frame'" != "" {
        capture frame drop `frame'
        frame create `frame' int dimension double value
        forvalues i = 1/`dim' {
            frame post `frame' (`i') (`composed'[1, `i'])
        }
    }
    return scalar length = `length'
    return scalar density = `density'
    return scalar entropy = `entropy'
    if "`with'" != "" return scalar proximity = `proximity'
    if `zscore' return scalar size = `size'
    return local neighbors `"`near'"'
    if "`method'" == "predication" & `n' == 2 return local taken `"`taken'"'
    return matrix similarity = `near_s'
    return matrix vector = `composed'
end

version 17.0
mata:

real colvector _tx_cos(real matrix V, real colvector len, real rowvector q)
{
    return((V * q') :/ (len * sqrt(q * q')))
}

// The rows with the highest similarity, the first word first among equals.
real colvector _tx_nearest(real colvector s, real scalar top)
{
    real colvector o
    o = order((-editmissing(s, -1e300), (1::rows(s))), (1, 2))
    return(o[|1 \ min((top, rows(s)))|])
}

// The rows of the words of a text, the unknown ones in missing.
real colvector _tx_rows(string colvector word, string scalar text, string scalar missing)
{
    string rowvector asked
    real colvector out, row
    real scalar i

    asked = tokens(ustrregexra(ustrlower(text), "[^\p{L}\p{N}' -]", " "))
    out = J(0, 1, .)
    for (i = 1; i <= cols(asked); i++) {
        row = selectindex(word :== asked[i])
        if (length(row)) out = out \ row[1]
        else missing = strtrim(missing + " " + asked[i])
    }
    return(out)
}

void _tx_compose()
{
    string colvector word, near
    real matrix V
    real colvector len, at, s, near_to, chosen, sp, sa, order_, keep, ux, uy, active
    real rowvector q, u, v, t
    string scalar method, missing, list, text, best
    string rowvector choices
    real scalar dim, i, j, n, a, b, c, top, z, avg, sd, high, lambda, one

    dim = strtoreal(st_local("dim"))
    word = st_sdata(., "word")
    V = editmissing(st_data(., "v" :+ strofreal(1..dim)), 0)
    len = sqrt(rowsum(V :^ 2))
    method = st_local("method")
    missing = ""

    if (st_local("choices") != "") {
        // the sum of the question's words against the sum of each answer's; unknown words are passed over
        choices = tokens(st_local("choices"))
        at = _tx_rows(word, st_local("words"), missing)
        if (!length(at)) {
            st_local("missing", missing)
            return
        }
        q = colsum(V[at, .])
        high = .
        for (i = 1; i <= cols(choices); i++) {
            text = subinstr(subinstr(subinstr(choices[i], char(96), ""), char(39) + char(39), ""), char(34), "")
            missing = ""
            at = _tx_rows(word, text, missing)
            avg = .
            if (length(at)) {
                u = colsum(V[at, .])
                avg = (u * q') / sqrt((u * u') * (q * q'))
            }
            st_local("score" + strofreal(i), strofreal(avg, "%18.0g"))
            if (avg < . & (high >= . | avg > high)) {
                high = avg
                best = text
            }
        }
        st_local("missing", "")
        st_local("best", best)
        return
    }

    at = _tx_rows(word, st_local("words"), missing)
    st_local("missing", missing)
    if (missing != "") return
    n = length(at)

    if (st_local("asymmetric") != "") {
        u = V[at[1], .]
        v = V[at[2], .]
        z = strtoreal(st_local("threshold"))
        avg = (u * v') / (len[at[1]] * len[at[2]])
        ux = (u' :> z)
        uy = (v' :> z)
        active = ux :& uy
        sd = sum(u' :* ux)
        st_local("s_cosine", strofreal(avg, "%18.0g"))
        a = sum(u' :* active) / sd
        st_local("s_weedsprec", strofreal(a, "%18.0g"))
        st_local("s_cosweeds", strofreal(sqrt(a * avg), "%18.0g"))
        b = sum(rowmin((u', v')) :* active) / sd
        st_local("s_clarkede", strofreal(b, "%18.0g"))
        // Lenci and Benotto (2012): u is included in v and v is not included in u
        st_local("s_invcl", strofreal(sqrt(b * (1 - sum(rowmin((u', v')) :* active) / sum(v' :* uy))), "%18.0g"))
        // the projection of u on v, as long as the longer of the two vectors goes
        c = abs(u * v') / len[at[1]] / max((len[at[1]], len[at[2]]))
        st_local("s_kintsch", strofreal(c, "%18.0g"))
        return
    }

    a = strtoreal(st_local("a"))
    b = strtoreal(st_local("b"))
    c = strtoreal(st_local("c"))
    u = V[at[1], .]
    if (n > 1) v = V[at[2], .]
    q = u
    if (n > 1) {
        if (method == "add") q = colsum(V[at, .])
        else if (method == "weighted") q = a * u + b * v
        else if (method == "multiply") for (i = 2; i <= n; i++) q = q :* V[at[i], .]
        else if (method == "combined") q = a * u + b * v + c * (u :* v)
        else if (method == "dilation") q = (u * u') * v + (strtoreal(st_local("lambda")) - 1) * (u * v') * u
        else if (method == "convolution")
            for (j = 2; j <= n; j++) {
                v = V[at[j], .]
                t = J(1, dim, 0)
                // p_i = sum of u_j v_(i - j), the subscripts from 1, as LSAfun reads the formula
                for (i = 0; i < dim; i++) t = t + q[i + 1] * v[mod((0..dim - 1) :- i :- 1, dim) :+ 1]
                q = t
            }
        else {
            // Kintsch (2001): of the words nearest the predicate, those nearest the argument come along
            sp = _tx_cos(V, len, u)
            sp[at[1]] = .
            keep = selectindex(sp :< .)
            order_ = keep[_tx_nearest(sp[keep], strtoreal(st_local("activate")))]
            sa = _tx_cos(V[order_, .], len[order_], v)
            one = strtoreal(st_local("k"))
            q = u + v
            list = ""
            if (one) {
                chosen = order_[_tx_nearest(sa, one)]
                q = q + colsum(V[chosen, .])
                for (i = 1; i <= length(chosen); i++) list = list + " " + word[chosen[i]]
            }
            st_local("taken", strtrim(list))
        }
    }

    s = _tx_cos(V, len, q)
    // the words asked for are not their own neighbours
    for (i = 1; i <= n; i++) s[at[i]] = .
    keep = selectindex(s :< .)
    z = strtoreal(st_local("zscore"))
    top = strtoreal(st_local("top"))
    near_to = keep[_tx_nearest(s[keep], top)]
    st_local("density", strofreal(mean(s[near_to]), "%18.0g"))
    if (z) {
        // Buchanan and others (2001): the words more than z standard deviations above the average similarity
        avg = mean(s[keep])
        sd = sqrt(variance(s[keep]))
        chosen = select(keep, (s[keep] :- avg) :/ sd :> z)
        near_to = length(chosen) ? chosen[_tx_nearest(s[chosen], rows(chosen))] : J(0, 1, .)
        st_local("size", strofreal(length(chosen)))
        st_local("density", length(chosen) ? strofreal(mean(s[chosen]), "%18.0g") : ".")
    }
    st_local("length", strofreal(sqrt(q * q'), "%18.0g"))
    // as LSAfun computes it: log of the number of dimensions less the entropy of the components
    t = select(q, q :> 0)
    st_local("entropy", strofreal(log(dim) - sum(t :* log(t)), "%18.0g"))
    if (st_local("with") != "") {
        missing = ""
        at = _tx_rows(word, st_local("with"), missing)
        if (missing != "") {
            st_local("missing", missing)
            return
        }
        u = V[at[1], .]
        st_local("proximity", strofreal((u * q') / sqrt((u * u') * (q * q')), "%18.0g"))
    }
    list = ""
    for (i = 1; i <= length(near_to); i++) list = list + " " + word[near_to[i]]
    st_local("near", strtrim(list))
    st_local("composed", "__txcomposed")
    st_matrix("__txcomposed", q)
    st_local("near_s", "__txnear")
    st_matrix("__txnear", length(near_to) ? s[near_to] : J(1, 1, .))
}
end
