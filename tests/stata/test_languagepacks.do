* taggers and lemmas of other languages
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 2
generate str244 t = cond(_n == 1, "Die Häuser waren größer als die alten Kirchen.", "Die Kinder spielen in den Gärten.")
generate int docid = _n
tx set t, id(docid)
capture tx token, name(w) language(german) lemma
assert _rc == 601

tx install, from("`repo'") languages(german french spanish italian portuguese dutch swedish norwegian danish finnish russian) nomenu
assert "`r(failed)'" == "" | !strpos("`r(failed)'", "txde")
discard

tx token, name(w) language(german) lemma nolower punct
tx annotate, tokens(w) tagger(german) frame(a) replace
frame a {
    list token tag lemma if docid == 1
    assert tag[2] == "NOUN" & lemma[2] == "haus"
    assert tag[3] == "AUX" & lemma[3] == "sein"
    assert lemma == token if tag == "PUNCT"
    quietly count if lemma == "kirche"
    assert r(N) == 1
}
tx annotate, tokens(w) frame(a) replace
frame a: assert lemma[3] == "sein"
tx token, name(l) language(german) lemma replace
tx kwic "Haus", tokens(l)
assert r(N_matches) == 1

* each language: one sentence, the lemma of a plain verb or noun form
local n 0
foreach case in "french|Les enfants mangeaient des pommes.|manger|pomme" "spanish|Los niños comían manzanas.|comer|manzana" ///
    "italian|I bambini mangiavano le mele.|mangiare|mela" "portuguese|Os meninos comiam maçãs.|comer|maçã" ///
    "dutch|De kinderen aten appels.|eten|appel" "swedish|Barnen åt äpplen i husen.|äta|hus" ///
    "norwegian|Barna spiste eplene i husene.|spise|hus" "danish|Børnene spiste æblerne i husene.|spise|hus" ///
    "finnish|Lapset söivät omenoita taloissa.|syödä|talo" "russian|Дети ели яблоки в домах.|есть|дом" {
    gettoken language rest : case, parse("|")
    gettoken bar rest : rest, parse("|")
    gettoken text rest : rest, parse("|")
    gettoken bar rest : rest, parse("|")
    gettoken one rest : rest, parse("|")
    gettoken bar two : rest, parse("|")
    clear
    set obs 1
    generate str244 t = "`text'"
    generate int docid = 1
    tx set t, id(docid)
    tx token, name(w) language(`language') nolower punct replace
    tx annotate, tokens(w) tagger(`language') frame(a) replace
    frame a {
        list token tag lemma, noobs
        quietly count if lemma == "`one'" | lemma == "`two'"
        display "CASE `language' " r(N)
    }
}
display "PASS test_languagepacks"
