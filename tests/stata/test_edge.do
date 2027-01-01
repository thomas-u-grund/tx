* edge cases of every kind: nothing to work on, dollar signs and quotes, very long texts, more topics than documents
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txen, from("`repo'") replace

* no data at all: a message about the data, not about a temporary variable
capture tx gold sample, n(2) generate(s)
assert _rc == 2000

input str80 text str10 g y x
"the cat sat on the mat and saw a dog"        "a" 1 0
"taxes are too high for the dogs of the town" "b" 2 1
"cats and dogs are happy on the mat today"    "a" 1 0
"the government cut taxes for the town"       "b" 2 1
"a dog is not a cat and a cat is not a dog"   "a" 1 0
"the harvest was bad and taxes rose again"    "b" 2 1
end
generate id = _n
tx set text, id(id)
tx token, name(t)
tx dtm, name(m) tokens(t)

* option values keep their dollar signs (they were expanded again on the way to the subcommand)
replace text = "costs \$HOME today" in 1
global HOME "the"
tx find "\$" + "{HOME}", generate(f)
assert f == 0
tx find "\$" "HOME", generate(f) replace
assert f == (_n == 1)
replace text = "the cat sat on the mat and saw a dog" in 1
global HOME
capture tx find "", generate(e)
assert _rc == 198
capture tx find "cat", without(`""') generate(e)
assert _rc == 198
capture confirm variable e
assert _rc

* categories with characters Stata would expand
capture tx gold code using q.html, categories(a \$b) noopen
assert _rc == 198

* more topics than documents
frame create links
frame links {
    set obs 2
    generate from = _n
    generate to = _n + 1
}
capture tx rtm, dtm(m) k(100) links(links)
assert _rc == 198

* no document of the dtm has a value of the outcome
generate nothing = .
capture tx dictlearn nothing, saving(d.csv) dtm(m)
assert _rc == 2000

* one document: nothing to compare
preserve
keep in 1
tx token, name(one)
tx dtm, name(om) tokens(one)
capture tx plot heatmap, dtm(om)
assert _rc == 2000
capture tx plot dendrogram, dtm(om)
assert _rc == 2000
restore

* nothing to find: empty frames, not "variable name not found"
preserve
replace text = "it is so and so"
tx token, name(plain) nolower punct
tx annotate, tokens(plain) tagger(english) nounphrases(np) entities(en)
assert r(N_phrases) == 0 & r(N_entities) == 0
frame np: assert _N == 0
frame en: assert _N == 0
replace text = "I saw Abraham Lincoln near the old stone bridge."
tx token, name(named) nolower punct
tx annotate, tokens(named) tagger(english) nounphrases(np) entities(en) replace
frame en: assert name[1] == "Abraham Lincoln" & words[1] == 2
frame np {
    count if phrase == "old stone bridge" & words == 3 & head == "bridge"
    assert r(N) == 6
}
restore

* a long word goes into a list of top words shortened; a long word does not damage a saved model
preserve
replace text = text + " " + 3000 * "q"
tx token, name(lt)
tx dtm, name(lm) tokens(lt)
tx lda, dtm(lm) k(2) name(ll)
tx dir
restore

* very long texts
preserve
keep in 1/3
drop text
generate strL text = "the cat sat on the mat. " * 3000 in 1
replace text = ("word " * 100000) + "end." in 2
replace text = "a " * 70000 + "b" * 2000 in 3
tx token, name(vl)
tx kwic "cat", tokens(vl)
assert r(N_matches) == 3000
timer clear 1
timer on 1
tx exercise, type(cloze) generate(z)
timer off 1
quietly timer list 1
assert r(t1) < 60
tx annotate, tokens(vl) tagger(english) frame(an)
frame an: assert ustrlen(token[_N]) == 2000
capture tx strdist text, to(`"`=2000*"abcdefghij"'"') generate(sd) method(lv)
assert _rc
replace text = "The cat sat. " * 12000 in 1
capture tx summarize, frame(su)
assert _rc
restore

display "PASS test_edge"
