* one command on the first n documents of a fixed random order of the UK housing debates: bench.do repo data n what [model]
args repo data n what model
clear all
set more off
set processors 8
adopath ++ "`repo'/ado"
adopath ++ "`repo'/plugins/macos"
tx use "`data'", clear
set seed 1
gen double r = runiform()
sort r
keep in 1/`n'
tx set text, id(id)
gen byte lords = house == "Lords"
gen byte first = year < 2023
timer on 1
if "`what'" == "load" {
}
else if inlist("`what'", "token", "stats", "sentiment", "summarize") {
}
else if "`what'" != "embed" quietly tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5)
timer off 1
timer on 2
if "`what'" == "dtm" quietly tx dtm, name(m2) stopwords(english) numbers(drop) mindocfreq(5)
if "`what'" == "token" quietly tx token, name(w)
if "`what'" == "stats" quietly tx stats, words sentences flesch mtld
if "`what'" == "sentiment" quietly tx sentiment text, whole
if "`what'" == "summarize" quietly tx summarize, sentences(2) generate(short)
if "`what'" == "keyness" quietly tx keyness, dtm(m) by(lords) target(1) frame(k)
if "`what'" == "lda" quietly tx lda, dtm(m) k(20) generate(t)
if "`what'" == "stm" quietly tx stm, dtm(m) k(20) prevalence(i.lords) generate(t)
if "`what'" == "lsa" quietly tx lsa, dtm(m) k(50) generate(l)
if "`what'" == "scale" quietly tx scale, dtm(m) generate(theta)
if "`what'" == "nb" quietly tx train lords, dtm(m) name(c) method(nb) cv(5)
if "`what'" == "logit" quietly tx train lords, dtm(m) name(c) method(logit) lambda(2) cv(5)
if "`what'" == "sim" {
    local one = id[1]
    quietly tx sim, dtm(m) to(`one') generate(s)
}
if "`what'" == "dup" quietly tx dup, generate(g) shingle(5) threshold(.8)
if "`what'" == "embed" quietly tx embed, model("`model'") name(v)
if "`what'" == "ppi" {
    gen double mc = runiform() + .2 * lords
    gen double h = mc + rnormal() / 5 if runiform() < .1
    quietly tx ppi regress mc first lords, gold(h) cluster(speaker)
}
timer off 2
quietly timer list
display "BENCH `what' `n' " r(t2) " setup " r(t1)
exit, clear STATA
