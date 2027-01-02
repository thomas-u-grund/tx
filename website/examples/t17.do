*@ sequence
tx webuse inaugural, clear
tx reshape, unit(sentence) frame(sent) replace
frame change sent
describe, simple
*@ seqlda
tx set
tx dtm, name(s) stopwords(english) numbers(drop) stem mindocfreq(5)
tx lda, dtm(s) k(4) method(gibbs) sequence(docid) generate(topic) frame(t) seed(1)
frame t: list if rank <= 5, noobs sepby(topic)
frame change default
*@ seeded
* name a few words for each topic you care about; the unit is the sentence
file open f using words.txt, write replace
file write f "economy" _tab "tax*" _n "economy" _tab "trade" _n "economy" _tab "money" _n "economy" _tab "tariff*" _n "economy" _tab "econom*" _n
file write f "war" _tab "war" _n "war" _tab "arm*" _n "war" _tab "enemy" _n "war" _tab "militar*" _n "war" _tab "peace" _n
file write f "freedom" _tab "freedom" _n "freedom" _tab "liberty" _n "freedom" _tab "free" _n
file close f
frame change default
tx webuse inaugural, clear
tx reshape, unit(sentence) frame(sent) replace
frame change sent
tx set
tx dtm, name(u) stopwords(english) numbers(drop) mindocfreq(5)
tx lda, dtm(u) seedwords(words.txt) residual(4) generate(d) frame(st) seed(1)
frame st: list topic rank prob if rank <= 6 & topic <= 3, noobs sepby(topic)
*@ periods
* d1, d2 and d3 are the shares of economy, war and freedom in each sentence
generate period = cond(year < 1865, 1, cond(year < 1933, 2, 3))
label define period 1 "1789-1861" 2 "1865-1929" 3 "1933-2025"
label values period period
table period, statistic(mean d1 d2 d3) nformat(%5.3f)
regress d1 year, vce(cluster docid)
*@ seeds
* the same with two other seeds
forvalues s = 2/3 {
    quietly tx lda, dtm(u) seedwords(words.txt) residual(4) generate(z) seed(`s') replace
    table period, statistic(mean z1 z2 z3) nformat(%5.3f)
    drop z1-z7
}
frame change default
*@ stm
tx dtm, name(st) stopwords(english) numbers(drop) stem mindocfreq(3) replace
encode party, generate(pty)
tx stm, dtm(st) k(5) prevalence(i.pty c.year) gammaprior(l1) sigmaprior(0.5) generate(g) frame(sw) replace
frame sw: list if rank <= 5, noobs sepby(topic)
*@ bar
tx webuse inaugural, clear
tx reshape, unit(sentence) frame(sent) replace
frame change sent
tx set
tx dtm, name(u) stopwords(english) numbers(drop) mindocfreq(5) replace
tx lda, dtm(u) seedwords(words.txt) residual(4) generate(d) seed(1)
generate period = cond(year < 1865, 1, cond(year < 1933, 2, 3))
label define period 1 "1789-1861" 2 "1865-1929" 3 "1933-2025", replace
label values period period
graph bar d1 d2 d3, over(period) legend(order(1 "economy" 2 "war" 3 "freedom") rows(1)) ytitle("mean share of a sentence")
graph export t17-periods.svg, replace
frame change default
