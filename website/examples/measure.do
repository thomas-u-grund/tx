*@ dictfile
type topics.csv
*@ dict
tx webuse inaugural, clear
tx set speech, id(docid)
tx dict using topics.csv, generate(d_) proportion
list president year d_economy d_war d_freedom in -6/l, noobs
*@ dictgraph
twoway (line d_economy year) (line d_war year) (line d_freedom year), ///
    legend(order(1 "economy" 2 "war" 3 "freedom") rows(1) position(6)) ///
    ytitle("share of words") xtitle("year of address") name(g, replace)
graph export topics.svg, replace
*@ sim
tx dtm, name(m) stopwords(english) stem
tx sim, dtm(m) to("2021-Biden") weighting(tfidf) generate(like_biden)
gsort -like_biden
list president year like_biden in 1/6, noobs
*@ simframe
tx sim, dtm(m) frame(near) top(2) weighting(tfidf) replace
frame near: list if docid == "1961-Kennedy" | docid == "1981-Reagan" | docid == "2009-Obama", noobs sepby(docid)
*@ simdist
tx sim, dtm(m) to("2021-Biden") measure(jensenshannon) generate(far_biden)
sort far_biden
list president year far_biden in 1/6, noobs
*@ scale
tx dtm, name(sc) stopwords(english) numbers(drop) mindocfreq(5)
tx scale if year >= 1945, dtm(sc) generate(position) se(position_se) frame(words) replace
sort position
list president year position position_se if year >= 1945, noobs sep(0)
*@ wordscores
generate expert = cond(president == "Reagan" & year == 1981, 1, cond(president == "Obama" & year == 2009, -1, .))
tx scale if year >= 1945, dtm(sc) reference(expert) generate(score) rescaled(score_lbg)
list president year score score_lbg if year >= 2000, noobs sep(0)
*@ sentiment
tx webuse reviews, clear
tx set review, id(id)
tx sentiment
list stars sent_compound review, noobs string(55)
*@ sentstars
tabstat sent_compound, by(stars) statistics(mean n)
*@ whole
tx sentiment, whole generate(w_)
list sent_compound w_compound review in 1/4, noobs string(55)
*@ dup
tx webuse comments, clear
tx set comment, id(id)
tx dup, generate(copy)
list id copy comment, noobs string(60) sep(0)
*@ dup2
list comment in 1/2, noobs string(200)
tx dup, generate(copy) threshold(.7) replace
list id copy comment, noobs string(60) sep(0)
*@ dupdrop
bysort copy (id): drop if _n > 1 & !missing(copy)
count
