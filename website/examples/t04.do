*@ freq
tx webuse inaugural, clear
keep if inlist(party, "Democratic", "Republican")
tx dtm, name(m) stopwords(english) numbers(drop)
tx freq, dtm(m) by(party) top(8)
*@ cloud
tx plot cloud, dtm(m) top(120) vertical(30) title("What inaugural addresses talk about")
graph export t04-cloud.svg, replace
*@ colors
tx plot cloud, dtm(m) top(120) vertical(30)                             ///
    colors("11 93 30" "0 190 45" "5 25 10" "105 180 0" "0 140 75")
graph export t04-cloud-green.svg, replace
*@ keyness
tx keyness, dtm(m) by(party) target("Democratic") reference("Republican") top(12) frame(k)
tx plot keyness, frame(k) title("Democrats compared with Republicans")
graph export t04-keyness.svg, replace
*@ zipf
tx plot zipf, dtm(m)
graph export t04-zipf.svg, replace
