*@ look
tx webuse comments, clear
list id comment in 1/4, noobs string(80)
*@ dup
tx dup, generate(copy) threshold(.7) replace
list id copy comment, noobs string(60) sepby(copy)
*@ sim
tx webuse inaugural, clear
tx dtm, name(m) stopwords(english) numbers(drop) stem
tx sim, dtm(m) to("2021-Biden") weighting(tfidf) generate(like)
gsort -like
list docid party like in 1/8, noobs
*@ map
tx lsa, dtm(m) dim(10) generate(d)
tx map d1-d10, generate(x y) method(tsne) perplexity(10)
keep if year >= 1900
tx plot map x y, over(party) label(president) title("Speeches that use similar words lie close")
graph export t07-map.svg, replace
*@ ca
tx webuse inaugural, clear
keep if year >= 1945
tx dtm, name(ca) stopwords(english) numbers(drop) mindocfreq(5) replace
tx ca, dtm(ca) frame(cawords) generate(axis) replace
tx plot ca, frame(cawords) generate(axis) label(docid) top(15)
graph export t07-ca.svg, replace
