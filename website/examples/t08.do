*@ scale
tx webuse inaugural, clear
keep if year >= 1945
tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(3)
tx scale, dtm(m) generate(position) se(position_se) frame(words)
*@ list
sort position
list docid party position position_se, noobs
*@ plot
tx plot scale position, se(position_se) label(docid) title("Wordfish positions of speeches since 1945")
graph export t08-scale.svg, replace
*@ words
frame words: describe, short
*@ wordscores
generate expert = cond(president == "Reagan" & year == 1981, 1, cond(president == "Obama" & year == 2009, -1, .))
tx scale if year >= 1945, dtm(m) reference(expert) generate(score) rescaled(score_lbg)
list president year score score_lbg if year >= 2000, noobs sep(0)
