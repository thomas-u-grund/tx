*@ load
tx webuse housing_sample, clear
keep if kind == 1 & inlist(party, "Con", "Lab")
generate since2019 = year - 2019
label variable since2019 "years since 2019"
generate byte labour = party == "Lab"
generate byte governing = (party == "Con" & date < td(5jul2024)) | (party == "Lab" & date >= td(5jul2024))
label define lab 0 "Conservative" 1 "Labour"
label values labour lab
label define gov 0 "In opposition" 1 "In government"
label values governing gov
tabulate labour governing
*@ set
tx set text, id(doc)
tx stats
summarize tx_words, detail
drop if tx_words < 30
tabulate labour governing
*@ read
sort doc
list party year text in 1/3, noobs string(300)
*@ dtm
tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) drop(hon noble friend friends lord lords lady gentleman member members rt mr)
tx freq, dtm(m) top(15)
*@ cloud
tx plot cloud, dtm(m)
graph export t20-cloud.svg, replace
*@ keygov
tx keyness, dtm(m) by(governing) target(In government) measure(lr) top(12)
*@ keygovplot
tx keyness, dtm(m) by(governing) target(In government) measure(lr) top(40) frame(kg)
tx plot keyness, frame(kg) top(12)
graph export t20-keygov.svg, replace
*@ keylab
tx keyness, dtm(m) by(labour) target(Labour) measure(lr) top(12)
*@ kwic
tx token, name(w)
tx kwic "supply", tokens(w) window(6) top(8)
*@ dict
file open f using housing.csv, write replace
file write f "supply,build*" _n
file write f "supply,built" _n
file write f "supply,supply" _n
file write f "supply,planning" _n
file write f "supply,developer*" _n
file write f "supply,construction" _n
file write f "affordability,afford*" _n
file write f "affordability,rent" _n
file write f "affordability,rents" _n
file write f "affordability,cost*" _n
file write f "affordability,price*" _n
file write f "affordability,mortgage*" _n
file write f "homelessness,homeless*" _n
file write f "homelessness,temporary accommodation" _n
file write f "homelessness,rough sleep*" _n
file write f "homelessness,evict*" _n
file write f "safety,cladding" _n
file write f "safety,fire" _n
file write f "safety,damp" _n
file write f "safety,mould" _n
file write f "safety,unsafe" _n
file write f "safety,safety" _n
file close f
tx dict using housing.csv, generate(d_) proportion
summarize d_*
tabstat d_supply d_affordability d_homelessness d_safety, by(governing) statistics(mean) format(%7.4f)
tabstat d_supply d_affordability d_homelessness d_safety, by(labour) statistics(mean) format(%7.4f)
*@ reg
regress d_supply i.governing##i.labour, vce(cluster memberid)
*@ regplot
margins governing#labour
marginsplot, name(mp, replace)
graph export t20-supply.svg, replace
*@ searchk
tx searchk, dtm(m) k(5 8 11 14) seed(1) frame(fits)
tx plot searchk, frame(fits)
graph export t20-searchk.svg, replace
*@ stm
tx stm, dtm(m) k(8) prevalence(i.governing i.labour c.since2019) name(s) generate(topic) frame(words) seed(1)
frame words: list topic rank prob frex if rank <= 7, noobs sepby(topic)
*@ topics
tx plot topics, frame(words) top(7)
graph export t20-topics.svg, replace
*@ effect
tx effect i.governing i.labour c.since2019, model(s) draws(100) seed(1)
*@ effectplot
tx plot effects, topic(1 2 6 7 8)
graph export t20-effects.svg, replace
*@ check
tx stm, dtm(m) k(11) prevalence(i.governing i.labour c.since2019) name(s11) generate(alt) frame(words11)
frame words11: list topic rank prob frex if rank <= 5, noobs sepby(topic)
*@ checkeffect
tx effect i.governing i.labour c.since2019, model(s11) draws(100) seed(1)
*@ top
gsort -topic1
list party year text in 1/3, noobs string(200)
