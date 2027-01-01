* tx plot: every kind draws, and wrong input is refused. The pictures are written to files to be looked at.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set seed 2
set obs 30
generate key = "doc" + string(_n)
generate party = cond(_n <= 15, "left", "right")
generate strL text = ""
local left "tax school health worker union climate public care"
local right "border police market family freedom trade security growth"
local both "the we our country people will must today and for"
forvalues i = 1/30 {
    local words
    local own = cond(`i' <= 15, "`left'", "`right'")
    forvalues j = 1/60 {
        local pool = cond(runiform() < .5, "`own'", "`both'")
        local words `words' `: word `=runiformint(1, wordcount("`pool'"))' of `pool''
    }
    quietly replace text = "`words'" in `i'
}
tx set text, id(key)
tx token, name(w)
tx dtm, name(m) tokens(w)

tx plot cloud, dtm(m) top(25) name(c, replace)
graph export cloud.png, name(c) width(900) replace
tx keyness, dtm(m) by(party) target(left) frame(k)
tx plot cloud, dtm(m) top(25) vertical(40) name(cv, replace)
graph export cloudv.png, name(cv) width(900) replace
capture noisily tx plot cloud, dtm(m) vertical(101)
assert _rc == 198
tx keyness, dtm(m) by(party) target(left) frame(k) replace
tx plot keyness, frame(k) top(8) name(k, replace)
graph export keyness.png, name(k) width(900) replace
tx plot zipf, dtm(m) name(z, replace)
graph export zipf.png, name(z) width(900) replace
tx plot dispersion "tax" "border", tokens(w) name(d, replace)
graph export dispersion.png, name(d) width(900) replace
assert _N == 30

tx scale, dtm(m) generate(pos) se(pos_se)
tx plot scale pos, se(pos_se) label(key) name(s, replace)
graph export scale.png, name(s) width(900) replace

tx lda, dtm(m) k(3) generate(t_) frame(words) alpha(.1)
tx plot topics, frame(words) top(5) name(t, replace)
graph export topics.png, name(t) width(900) replace
tx plot browser using browser.html, frame(words) theta(t_) label(key) replace
confirm file browser.html

encode party, generate(side)
tx stm, dtm(m) k(3) generate(s_) prevalence(i.side) name(model)
tx effect i.side, model(model)
tx plot effects, name(e, replace)
graph export effects.png, name(e) width(900) replace

tx plot dendrogram, dtm(m) label(key) name(h, replace)
graph export dendrogram.png, name(h) width(900) replace
tx plot heatmap, dtm(m) label(key) name(m2, replace)
graph export heatmap.png, name(m2) width(900) replace

* the word tree: counts, both sides, runs of words as one branch, and wrong input
preserve
clear
set obs 40
generate id = _n
generate str200 text = "we must build more homes for young families today"
quietly replace text = "we must build more houses for young people now" in 11/18
quietly replace text = "we must build a fairer country for all of us" in 19/24
quietly replace text = "we will not build more homes on the green belt" in 25/34
quietly replace text = `"they said "we must" and then did nothing at all"' in 35/40
tx set text, id(id)
tx token, name(wt)
tx plot wordtree "build", tokens(wt) side(both) frame(tr) name(w1, replace)
assert r(N_matches) == 34 & r(N_branches) == 8
graph export wordtree.png, name(w1) width(900) replace
frame tr {
    assert count == 34 if id == 1
    assert count == 28 if words == "more" & side == "right"
    assert count == 20 if words == "homes"
    assert count == 8 if words == "houses for young"
    assert count == 24 if words == "we must" & side == "left"
    assert count == 10 if words == "we will not"
    quietly count if words == "a fairer country for"
    assert r(N) == 1
}
* the frame must be free, or replace
capture tx plot wordtree "build", tokens(wt) frame(tr)
assert _rc == 110
tx plot wordtree "build", tokens(wt) frame(tr) replace branches(1) depth(1) name(w2, replace)
frame tr: assert _N == 2 & words[2] == "more"
* a phrase, to the left, only where id says, quotes among the words
tx plot wordtree "we must" if id > 30, tokens(wt) mincount(1) name(w3, replace)
assert r(N_matches) == 6
tx plot wordtree "young families", tokens(wt) side(left) name(w4, replace) title("Before young families")
capture tx plot wordtree "nowhere", tokens(wt)
assert _rc == 2000
capture tx plot wordtree "build", tokens(wt) mincount(100)
assert _rc == 2000
capture tx plot wordtree "build", tokens(wt) side(up)
assert _rc == 198
capture tx plot wordtree "build", tokens(wt) depth(0)
assert _rc == 198
restore
tx set text, id(key)

* many tied documents: the tree is cut at the nearest possible number; the heatmap refuses
preserve
clear
set obs 201
gen long docid = _n
gen str40 text = word("tax jobs war peace", 1 + mod(_n, 4)) + " " + word("health school farm", 1 + mod(_n, 3))
tx set text, id(docid)
tx dtm, name(ties) replace
tx plot dendrogram, dtm(ties) name(h2, replace)
capture tx plot heatmap, dtm(ties)
assert _rc == 198
restore
assert _N == 30

tx searchk, dtm(m) k(2 3 4) frame(fits)
tx plot searchk, frame(fits) name(sk, replace)
graph export searchk.png, name(sk) width(1200) replace
capture noisily tx plot searchk, frame(words)
assert _rc == 459

tx map s_*, generate(mx my) method(tsne) perplexity(5)
tx plot map mx my, over(party) name(mp, replace)
graph export mapover.png, name(mp) width(900) replace
tx plot map mx my, over(side) label(key) name(mp2, replace)
tx plot map mx my if _n < 10, name(mp3, replace)

tx ca, dtm(m) frame(cawords) generate(ca) replace
tx plot ca, frame(cawords) generate(ca) label(key) top(12) name(ca, replace)
graph export ca.png, name(ca) width(900) replace
capture noisily tx plot ca, frame(cawords) generate(nothing)
assert _rc == 111
assert _N == 30

capture noisily tx plot nothing
assert _rc == 198
capture noisily tx plot keyness, frame(words)
assert _rc == 459
ereturn clear
capture noisily tx plot effects
assert _rc == 301

* the comparison cloud
clear
input str40 speech str1 side
"tax tax tax budget people" "a"
"tax budget budget people" "a"
"war war peace peace people" "b"
"war peace army people" "b"
end
generate id = _n
tx set speech, id(id)
tx dtm, name(cmp) replace
tx plot cloud, dtm(cmp) by(side)
capture tx plot cloud, dtm(cmp) by(id) top(5)
assert _rc == 0
tx plot cloud, dtm(cmp) by(side) common
frame create chk
capture tx plot cloud, dtm(cmp) common
assert _rc == 198
tx plot cloud, dtm(cmp) sizes(3 8) mincount(2)
capture tx plot cloud, dtm(cmp) sizes(8 3)
assert _rc == 198
capture tx plot cloud, dtm(cmp) mincount(1000)
assert _rc == 2000
generate one = 1
capture tx plot cloud, dtm(cmp) by(one)
assert _rc == 198
display "PASS test_plot"
