* choosing K, new documents, Gibbs, supervised topics, permutation test, LSA, CA, summaries, coherence, GloVe, analogies.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 300
set seed 5
generate key = _n
generate byte side = mod(_n, 2)
local money "tax budget deficit spending revenue"
local health "hospital doctor nurse patient clinic"
generate str200 text = ""
forvalues i = 1/8 {
    quietly replace text = text + " " + cond(side, word("`money'", 1 + int(5 * runiform())), word("`health'", 1 + int(5 * runiform())))
}
replace text = text + " " + word("alpha beta gamma delta", 1 + mod(_n, 4))
generate double y = 3 * side + rnormal(0, .3)
tx set text, id(key)
tx dtm, name(m)

* number of topics
tx searchk, dtm(m) k(2 3) frame(sk)
matrix T = r(table)
assert rowsof(T) == 2 & T[1,1] == 2 & T[1,2] < 0 & T[1,3] == exp(-T[1,2])
frame sk: assert _N == 2
tx searchk, dtm(m) k(2) lda method(gibbs)
matrix T = r(table)
assert T[1,1] == 2 & T[1,4] < 0

* correlations of topics
tx stm, dtm(m) k(2) name(s) prevalence(i.side)
matrix C = r(corr)
assert reldif(C[1,2], -1) < 1e-8

* new documents: the same documents come out close to what the model learned
tx newdocs, model(s) dtm(m) generate(new)
assert r(N) == 300 & r(known) == 1 & r(perplexity) > 1
generate double gap = abs(new1 - topic1)
summarize gap, meanonly
assert r(mean) < .05

* a structural model and an LDA model
tx lda, dtm(m) k(2) name(l) generate(v) alpha(.1)
assert r(perplexity) > 1
tx newdocs, model(l) dtm(m) generate(nl)
assert abs(nl1 - v1) < .05
capture tx effect side, model(l)
assert _rc == 459

* Gibbs sampling: the two groups of words come apart, and the same seed repeats
tx lda, dtm(m) k(2) method(gibbs) generate(g) maxiter(300) stability(3) name(gm) frame(gw)
matrix S = r(stability)
assert S[1,1] > .9 & S[2,1] > .9
assert r(eta) > 0 & r(perplexity) > 1
summarize g1 if side, meanonly
local a = r(mean)
summarize g1 if !side, meanonly
display `a' " " r(mean)
assert abs(`a' - r(mean)) > .8
generate double first = g1
tx lda, dtm(m) k(2) method(gibbs) generate(g) maxiter(300) replace
assert g1 == first
tx newdocs, model(gm) dtm(m) generate(ng)
assert abs(ng1 - first) < .15

* supervised: the topics explain y
tx lda, dtm(m) k(2) response(y) fitted(yhat) generate(r) maxiter(300)
matrix B = r(coefficients)
assert abs(abs(B[1,1] - B[2,1]) - 3) < .5
correlate y yhat
assert r(rho) > .9

* permutation test
sort y
generate long position = _n
tx permtest side, dtm(m) k(2) reps(19)
matrix P = r(table)
assert P[1,2] == .05 & abs(P[1,1]) > .5
assert position == _n
generate byte noise = runiform() < .5
tx permtest noise, dtm(m) k(2) reps(19)
matrix P = r(table)
assert P[1,2] > .05
sort key

* a content covariate: the same topic in different words for two groups
generate byte place = mod(int((_n - 1) / 2), 2)
replace text = subinstr(text, "tax", "levy", .) if place
tx dtm, name(mc)

tx stm, dtm(mc) k(2) content(place) frame(cw) name(sc) heldout replace
assert r(N) == 300 & r(heldout) < 0
frame cw {
    assert group[1] == 0
    quietly count if group == 1 & prob == "levy" & rank <= 6
    assert r(N) == 0
    quietly count if group == 2 & prob == "levy" & rank <= 6
    assert r(N) == 1
    quietly count if group == 2 & prob == "tax" & rank <= 6
    assert r(N) == 0
}
tx effect side, model(sc)
tx newdocs, model(sc) dtm(mc) generate(zz)
assert r(N) == 300 & abs(zz1 + zz2 - 1) < 1e-8
tx stm, dtm(mc) k(2) content(place) kappa(jeffreys) replace
capture tx stm, dtm(mc) k(2) kappa(l1) replace
assert _rc == 198

quietly replace text = subinstr(text, "levy", "tax", .)
* LSA and correspondence analysis
tx lsa, dtm(m) dim(2) frame(words) generate(ls)
assert r(k) == 2
matrix D = r(sv)
assert D[1,1] >= D[2,1] & D[2,1] > 0
frame words: assert _N == 14
tx ca, dtm(m) dim(2) frame(words) replace
matrix V = r(sv)
assert V[1,1] <= 1 + 1e-12 & V[1,1] > .8 & V[1,1]^2 < r(inertia)
quietly summarize dim1 if side
local a = r(mean)
quietly summarize dim1 if !side
assert `a' * r(mean) < 0

* key sentences and coherence
clear
input str1 key str200 text
"a" "The library will close. The library has many books and the library is old. Cats sleep. Closing the library would hurt the town."
"b" "One sentence only."
"c" ""
end
tx set text, id(key)
tx summarize, sentences(2) generate(short) frame(sent)
assert r(N_sentences) == 5 & r(N_kept) == 3
assert strpos(short[1], "Cats") == 0 & strpos(short[1], "library") > 0
assert short[2] == "One sentence only." & short[3] == ""
frame sent: assert _N == 3 & rank <= 2
tx summarize if key == "a", sentences(1) generate(short) replace
assert short[2] == ""

frame create vec
frame vec {
    input str10 word double(v1 v2)
    "library" 1 0
    "books" .9 .1
    "town" .5 .5
    "cats" 0 1
    "sentence" 1 1
    end
}
tx coherence, vectors(vec) generate(c)
assert r(N) == 1 & c[1] > 0 & c[1] < 1 & missing(c[2]) & missing(c[3])

* analogies
frame create a
frame a {
    input str10 word double(v1 v2 v3)
    "man" 1 0 0
    "king" 1 1 0
    "woman" 0 0 1
    "queen" 0 1 1
    "apple" -1 -1 0
    end
}
tempname f
file open `f' using questions.txt, write replace
file write `f' ": royal" _n "man king woman queen" _n "man king woman apple" _n "man king woman pear" _n
file close `f'
tx analogy using questions.txt, vectors(a) detail(d)
assert r(N_questions) == 2 & r(skipped) == 1 & r(correct) == 1
frame d: assert section[1] == "royal" & questions[1] == 2 & correct[1] == 1

* linked documents: links within a side; the model finds the two groups and suggests partners from the same side
frame create links
frame links {
    set obs 150
    generate from = 2 * int((_n - 1) / 2) + 1 + 2 * mod(_n, 2)
    generate to = from + 4
    quietly replace from = from + 1 if mod(_n, 2) == 0
    quietly replace to = to + 1 if mod(_n, 2) == 0
}
clear
set obs 300
set seed 5
generate key = _n
generate str200 text = ""
forvalues i = 1/8 {
    quietly replace text = text + " " + cond(mod(_n, 2), word("tax budget deficit spending revenue", 1 + int(5 * runiform())), ///
        word("hospital doctor nurse patient clinic", 1 + int(5 * runiform())))
}
generate byte side = mod(_n, 2)
tx set text, id(key)
tx dtm, name(rm)
tx rtm, dtm(rm) k(2) links(links) suggest(sg) top(2) maxiter(300)
assert r(N) == 300 & r(N_links) > 100
matrix W = r(weight)
assert W[1,1] > 0 & W[2,1] > 0
assert abs(topic1[1] - topic1[2]) > .5
frame sg {
    assert _N == 600
    destring docid other, replace
    assert mod(docid, 2) == mod(other, 2)
}
capture tx rtm, dtm(rm) k(2) links(nothere)
assert _rc

* a hierarchy: one root with the common words, the two subjects below it
generate str300 more = text + " the and of the and of"
tx set more, id(key)
tx dtm, name(hm)
tx hlda, dtm(hm) frame(tree) depth(2) maxiter(200)
assert r(N) == 300 & r(N_nodes) >= 3
assert node1 == 1 & node2 > 1 & abs(nodeshare1 + nodeshare2 - 1) < 1e-12
frame tree: assert parent[1] == 0 & level[1] == 1 & documents[1] == 300 & strpos(words[1], "the")
quietly count if node2 == node2[1] & side != side[1]
assert r(N) == 0

* GloVe
clear
set obs 400
set seed 2
generate key = _n
generate str200 text = ""
forvalues i = 1/12 {
    quietly replace text = text + " " + cond(mod(_n, 2), word("tax budget deficit spending revenue", 1 + int(5 * runiform())), ///
        word("hospital doctor nurse patient clinic", 1 + int(5 * runiform())))
}
tx set text, id(key)
tx token, name(t)
tx vectors, tokens(t) frame(g) method(glove) dim(10)
assert r(N_words) == 10 & r(N_dim) == 10
tx similar tax, vectors(g) top(5)
foreach w in deficit spending budget revenue {
    assert strpos(`"`r(words)'"', "`w'") > 0
}

display "PASS test_models"
