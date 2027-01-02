* the commands of the exercises and the cheat sheet on the website
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txdata, from("`repo'/txdata") replace
tx webuse inaugural, clear
tx dtm, name(m) stopwords(english)
tx freq, dtm(m) top(5)
display "--- next ---"
tx token, name(w)
tx kwic "climate", tokens(w) window(6) top(50)
display "--- next ---"
generate post = year >= 1945
tx dtm, name(m2) stopwords(english) numbers(drop)
tx keyness, dtm(m2) by(post) target(1) reference(0) top(15)
display "--- next ---"
tx stats, words
twoway scatter tx_words year
display "--- next ---"
file open fh using freedom_order.csv, write replace
file write fh "freedom,free*" _n "freedom,liberty" _n "order,order" _n "order,law*" _n
file close fh
tx dict using freedom_order.csv, generate(fo_) proportion
tabstat fo_freedom fo_order, by(party)
display "--- next ---"
tx webuse reviews, clear
tx sentiment review
correlate stars sent_compound
gsort sent_compound
list review stars sent_compound in 1
display "--- next ---"
tx webuse messages, clear
tx gold sample, n(100) by(premium) generate(gold) seed(1)
tx gold code using c.html if gold, categories(complaint other) noopen replace
gen byte hand = truth if gold
tx dtm, name(m3) stopwords(english) stem
tx train hand, dtm(m3) name(c) cv(5)
tx webuse inaugural, clear
tx set speech, id(docid)
tx reshape, unit(sentence) frame(s) replace
tx token, name(w) stopwords(english) stem replace
tx dtm, name(m) tokens(w) mindocfreq(5) replace
tx dir
tx collocations, tokens(w)
tx stats, words sentences flesch replace
tx sentiment speech, replace
tx sim, dtm(m) to("2021-Biden") generate(like)
tx dup, generate(copy) threshold(.8)
tx plot dispersion "war" "peac*", tokens(w)
tx lsa, dtm(m) dim(10) generate(d)
tx map d1-d10, generate(x y)
tx plot map x y, over(party)
tx scale, dtm(m) generate(pos) se(se)
tx ca, dtm(m) frame(words)
tx save project, data replace
tx use project, clear replace
display "PASS test_site"
