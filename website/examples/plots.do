*@ load
tx webuse inaugural, clear
tx set speech, id(docid)
generate who = president + " " + string(year)
tx token, name(words) replace
tx dtm, name(m) stopwords(english) numbers(drop) replace
*@ cloud
tx plot cloud, dtm(m) top(90) vertical(30) name(cloud, replace)
graph export cloud.svg, name(cloud) replace
*@ keyness
tx dtm if inlist(party, "Democratic", "Republican") & year >= 1945, name(post) stopwords(english) numbers(drop)
tx keyness, dtm(post) by(party) target(Democratic) measure(lr) mincount(20) frame(key)
tx plot keyness, frame(key) top(12) name(keyness, replace)
graph export keyness.svg, name(keyness) replace
*@ dispersion
tx plot dispersion "war" "peace" if year >= 1945, tokens(words) name(dispersion, replace)
graph export dispersion.svg, name(dispersion) replace
*@ dendrogram
tx dtm if year >= 1945, name(recent) stopwords(english) numbers(drop) stem
tx plot dendrogram, dtm(recent) label(who) weighting(tfidf) name(tree, replace)
graph export dendrogram.svg, name(tree) replace
*@ topics
tx dtm, name(sm) stopwords(english) numbers(drop) stem mindocfreq(5)
tx stm, dtm(sm) k(4) generate(t_) frame(topicwords)
tx plot topics, frame(topicwords) top(8) name(topics, replace)
graph export topicwords.svg, name(topics) replace
tx plot browser using topicbrowser.html, frame(topicwords) theta(t_) label(who) replace
*@ map
tx map t_*, generate(x y) method(tsne) perplexity(10)
generate era = cond(year < 1865, 1, cond(year < 1945, 2, 3))
label define era 1 "before 1865" 2 "1865 to 1944" 3 "1945 on"
label values era era
tx plot map x y, over(era) name(docmap, replace)
graph export map.svg, name(docmap) replace
*@ searchk
tx searchk, dtm(sm) k(3 4 5 6 8) frame(fits)
tx plot searchk, frame(fits) name(searchk, replace)
graph export searchk.svg, name(searchk) replace
*@ ca
tx dtm if year >= 1945, name(plain) stopwords(english) numbers(drop)
tx ca if year >= 1945, dtm(plain) frame(cawords) generate(ca) replace
tx plot ca if year >= 1945, frame(cawords) generate(ca) label(who) top(20) name(ca, replace)
graph export ca.svg, name(ca) replace
