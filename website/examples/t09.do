*@ fit
tx webuse residents, clear
* the invented comments often end in one of five stock phrases: take them out first
foreach phrase in " and nobody answers our letters" " and it has been like this for months" " which the council should look at" " especially for older people" " as my neighbours also say" {
    replace comment = subinstr(comment, "`phrase'", "", 1)
}
tx dtm, name(m) stopwords(english) numbers(drop) stem
tx searchk, dtm(m) k(2 3 4 5 6) lda seed(1) frame(fits)
*@ searchk
tx plot searchk, frame(fits)
graph export t09-searchk.svg, replace
*@ searchkgibbs
tx searchk, dtm(m) k(2 3 4 5 6) lda method(gibbs) seed(1)
*@ lda
tx lda, dtm(m) k(4) method(gibbs) frame(words) generate(topic) alpha(0.1) seed(3)
frame words: list topic rank prob frex if rank <= 5, noobs sepby(topic)
*@ docs
gsort -topic1
list comment topic1 in 1/3, noobs string(80)
*@ seeds
* we invented the comments, so we know each one's subject; with real texts you would not
generate str8 subject = "park"
replace subject = "road" if regexm(comment, "road|junction|pavement|cycle|car park")
replace subject = "library" if regexm(comment, "ibrary|reading|book")
replace subject = "bus" if regexm(comment, "bus|number 12|timetable")
forvalues s = 1/10 {
    quietly tx lda, dtm(m) k(4) method(gibbs) alpha(0.1) seed(`s') generate(z) replace
    quietly egen double most = rowmax(z1 z2 z3 z4)
    quietly generate main = 1 if z1 == most
    forvalues j = 2/4 {
        quietly replace main = `j' if z`j' == most & main == .
    }
    quietly egen byte pair = tag(subject main)
    quietly count if pair
    display "seed `s': " r(N) " combinations of subject and main topic (4 is a perfect match)"
    drop most main pair z1-z4
}
*@ plot
tx plot topics, frame(words) top(6)
graph export t09-topics.svg, replace
*@ stm
tx webuse inaugural, clear
tx dtm, name(m) stopwords(english) numbers(drop) stem mindocfreq(3) replace
tx stm, dtm(m) k(5) prevalence(c.year) name(s) frame(sw) replace
frame sw: list if rank <= 5, noobs sepby(topic)
*@ effect
tx effect c.year, model(s)
