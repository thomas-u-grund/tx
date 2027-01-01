*@ keywords
tx webuse inaugural, clear
tx summarize speech, keywords frame(k) maxwords(3) mincount(4)
frame k: list in 1/10, noobs
*@ cloud
keep if inlist(party, "Democratic", "Republican")
tx dtm, name(m) stopwords(english) numbers(drop) replace
tx plot cloud, dtm(m) by(party) top(60) colors("59 91 219" "214 51 108")
graph export t16-cloud.svg, replace
*@ vectors
tx webuse inaugural, clear
tx token, name(w) stopwords(english) replace
tx vectors, tokens(w) frame(v) replace
*@ compose
tx compose american people, vectors(v)
*@ predication
tx compose american people, vectors(v) method(predication)
*@ choices
tx compose "the american people", vectors(v) choices("our nation" "a tax" "freedom and liberty")
