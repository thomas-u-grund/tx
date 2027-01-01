* tx train and tx predict
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set seed 3
set obs 120
generate key = "doc" + string(_n)
generate party = 1 + mod(_n, 3)
label define p 1 "left" 2 "centre" 3 "right"
label values party p
generate side = cond(party == 3, "conservative", "other")
generate strL text = ""
local w1 "tax school health worker union"
local w2 "budget reform europe balance dialogue"
local w3 "border police market family freedom"
local both "the we our country people will must today and for"
forvalues i = 1/120 {
    local own = party[`i']
    local words
    forvalues j = 1/30 {
        local pool = cond(runiform() < .25, "`w`own''", "`both'")
        local words `words' `: word `=runiformint(1, wordcount("`pool'"))' of `pool''
    }
    quietly replace text = "`words'" in `i'
}
tx set text, id(key)
tx dtm, name(m)
generate byte learn = _n <= 90
tx dtm if learn, name(train)
tx dtm if !learn, name(new)

foreach method in nb logit svm forest {
    tx train party if learn, dtm(train) name(`method') method(`method') cv(5) cvpredict(cv_`method') frame(w_`method')
    assert r(N) == 90 & r(N_classes) == 3
    assert r(accuracy) > .7
    assert !missing(cv_`method') == learn
    tx predict g_`method' if !learn, model(`method') dtm(new) probability(p_`method'_)
    assert r(N) == 30
    assert !missing(g_`method') == !learn
    quietly count if g_`method' == party & !learn
    assert r(N) >= 24
    assert "`: value label g_`method''" != ""
    assert "`: label (g_`method') 2'" == "centre"
}
assert abs(p_nb_1 + p_nb_2 + p_nb_3 - 1) < 1e-10 if !learn
assert abs(p_logit_1 + p_logit_2 + p_logit_3 - 1) < 1e-10 if !learn
assert "`: variable label p_nb_3'" == "probability of right"
frame w_nb: assert inlist(class, "left", "centre", "right")

* string classes, a choice among values, two classes
tx train side if learn, dtm(train) name(two) method(logit) weighting(tfidf) unit lambda(100 .1 .01) cv(5)
assert r(chosen) < 100
tx predict s if !learn, model(two) dtm(new) probability(q)
quietly count if s == side & !learn
assert r(N) >= 24
confirm string variable s
tx train side if learn, dtm(train) name(two) method(svm) weighting(bns) replace
tx train side if learn, dtm(train) name(bern) bernoulli prior(docfreq)

* models are objects
tx dir
tx save models.txdta, objects(nb two train new) replace
tx drop nb two
capture tx predict z, model(nb) dtm(new)
assert _rc == 111
tx use models.txdta, replace
tx predict z if !learn, model(nb) dtm(new)
// an existing variable only with replace; generate() is the same as naming it after the command
capture tx predict z, model(nb) dtm(new)
assert _rc == 110
tx predict z if !learn, model(nb) dtm(new) replace
tx predict if !learn, generate(z2) model(nb) dtm(new)
assert z2 == z
tx predict if !learn, generate(z2) model(nb) dtm(new) replace
assert z2 == z
capture tx predict z3, generate(z4) model(nb) dtm(new)
assert _rc == 198
assert z == g_nb

* wrong input
capture noisily tx train party, dtm(m) name(x) method(tree)
assert _rc == 198
capture noisily tx train party, dtm(m) name(x) lambda(1)
assert _rc == 198
capture noisily tx train party, dtm(m) name(x) smooth(1 2)
assert _rc == 198
generate one = 1
capture noisily tx train one, dtm(m) name(x)
assert _rc == 198
capture noisily tx train party, dtm(m) name(nb)
assert _rc == 110

* association rules: a pair that always goes together, and a word that never joins them
clear
input str4 key str40 text
"a" "bread butter jam"
"b" "bread butter"
"c" "bread butter tea"
"d" "tea milk"
"e" "milk jam"
end
tx set text, id(key)
tx dtm, name(k)
tx assoc, dtm(k) support(.4) confidence(.9) frame(rules)
assert r(N_rules) == 2 & r(N_docs) == 5
frame rules: assert support == .6 & confidence == 1 & abs(lift - 5 / 3) < 1e-12 & count == 3
frame rules: assert (lhs == "bread" & rhs == "butter") | (lhs == "butter" & rhs == "bread")
capture tx assoc, dtm(k) support(0) frame(rules) replace
assert _rc == 198

* a LIWC .dic file is read as a dictionary
file open d using liwc.dic, write text replace
file write d "%" _n "1" _tab "food" _n "2" _tab "drink" _n "%" _n "bread" _tab "1" _n "butter*" _tab "1" _n ///
    "tea" _tab "1" _tab "2" _n "milk" _tab "2" _n
file close d
tx dict using liwc.dic, generate(n_)
assert n_food == 2 + (key == "c") if inlist(key, "a", "b", "c")
assert n_drink == 2 if key == "d"

* a dictionary learnt from an outcome
clear
set seed 9
set obs 150
generate key = _n
generate strL text = ""
forvalues i = 1/150 {
    local words
    forvalues j = 1/20 {
        local words `words' `: word `=runiformint(1, 8)' of good bad red blue one two cat dog'
    }
    quietly replace text = "`words'" in `i'
}
generate score = 10 * (length(text) - length(subinword(text, "good", "", .))) / 4 / 20 ///
    - 10 * (length(text) - length(subinword(text, "bad", "", .))) / 3 / 20 + rnormal(0, .1)
tx set text, id(key)
tx dtm, name(s)
tx dictlearn score, dtm(s) saving(learnt.tsv)
assert r(N) == 150 & r(N_words) >= 2
local c = r(constant)
tx dict using learnt.tsv, generate(d_) proportion
generate fitted = d_score + `c'
correlate fitted score
assert r(rho) > .98
generate byte up = score > 0
tx dictlearn up, dtm(s) saving(learnt.tsv) logit replace
assert r(N_words) >= 2

* the suggested command scores as the matrix was made (stems, stop words, pairs of words, rare words trimmed): the
* outcome is planted as ten times the share of "run", in several forms, among all words but the stop words
clear
capture tx drop _all
set seed 4
set obs 300
generate key = _n
generate text = "the"
generate runs = floor(5 * runiform())
generate words = runs
forvalues i = 1/4 {
    replace text = text + " " + word("running runs run", 1 + floor(3 * runiform())) + " and" if runs >= `i'
}
forvalues i = 1/8 {
    generate byte more = runiform() < .5
    replace text = text + " of " + word("apples pears plums figs dates limes", 1 + floor(6 * runiform())) if more
    replace words = words + 1 if more
    drop more
}
replace text = text + " once" + string(_n) if mod(_n, 3) == 0
replace words = words + 1 if mod(_n, 3) == 0
generate y = 10 * runs / max(words, 1)
tx set text, id(key)
tx dtm if key <= 250, name(r) stopwords(english) stem mindocfreq(5) replace
tx dictlearn y, dtm(r) saving(runs.tsv) replace selection(plugin)
* documents the matrix was not made from are not learnt from as documents without words
assert r(N) == 250
tx dtm, name(r) stopwords(english) stem mindocfreq(5) replace
tx dictlearn y, dtm(r) saving(runs.tsv) replace
local score `"`r(score)'"'
local c = r(constant)
assert strpos(`"`score'"', "stem") & strpos(`"`score'"', "stopwords(english)")
`score'
generate fitted = s_y + `c'
correlate fitted y
assert r(rho) > .999
generate off = abs(fitted - y)
summarize off
assert r(mean) < .05
drop s_y fitted off
tx dtm, name(r) stopwords(english) stem ngrams(1 2) replace
capture noisily tx dictlearn y, dtm(r) saving(runs.tsv) replace
assert _rc == 198

* a labelled prediction against unlabelled truth, and words with apostrophes
clear
set obs 80
generate key = _n
generate byte truth = mod(_n, 2)
generate text = cond(truth, "can't won't isn't broken", "it's what's there fine") + " " + word("a b c d e", 1 + mod(_n, 5))
tx set text, id(key)
tx dtm, name(q)
tx dictlearn truth, dtm(q) saving(apos.tsv) logit replace
assert r(N_words) >= 1
tx dict using apos.tsv, generate(z_) proportion
generate byte said = truth
label define yn 0 "no" 1 "yes"
label values said yn
tx validate said truth
assert r(agreement) == 1
assert "`: value label truth'" == ""

* elastic net, nearest neighbours and boosted trees (values checked against glmnet, class and xgboost when written)
clear
set obs 100
generate key = _n
generate byte y = mod(_n, 3)
generate text = word("alpha beta gamma", 1 + y) + " " + word("a b c d e", 1 + mod(_n, 5)) + " " + word("f g h", 1 + mod(int(_n/7), 3))
tx set text, id(key)
tx dtm, name(z)
foreach opts in "method(logit) alpha(.5)" "method(logit) alpha(1) lambda(2)" "method(knn)" "method(knn) k(3 9) distweight cv(4)" ///
    "method(knn) distance(euclidean)" "method(boost) rounds(10)" "method(boost) rounds(2 8) maxdepth(2) lambda(2) cv(4)" {
    tx train y, dtm(z) name(n) `opts' replace
    assert r(N) == 100 & r(N_classes) == 3 & r(fit) == 1
    tx predict g, model(n) dtm(z) probability(p)
    assert g == y & abs(p1 + p2 + p3 - 1) < 1e-8
    drop g p*
}
tx train y, dtm(z) name(n) method(logit) alpha(1) lambda(3) frame(w) replace
frame w: count if weight == 0
assert r(N) > 0
* two classes
generate byte two = y == 1
tx train two, dtm(z) name(n) method(boost) rounds(5) replace
tx predict g, model(n) dtm(z)
assert g == two
foreach bad in "method(nb) alpha(.5)" "method(logit) k(3)" "method(knn) eta(.1)" "method(logit) alpha(2)" "method(knn) distance(x)" ///
    "method(boost) lambda(1 2)" {
    capture tx train two, dtm(z) name(n) `bad' replace
    assert _rc == 198
}

display "PASS test_train"
