*@ text
tx webuse inaugural, clear
keep if year == 1961
replace speech = substr(speech, strpos(speech, "The world is very different"), 600)
replace speech = substr(speech, 1, strrpos(speech, "."))
*@ cloze
tx exercise speech, generate(test) key(answers)
display test[1]
display answers[1]
*@ ctest
tx exercise speech, generate(c) type(ctest)
display c[1]
*@ jumble
tx exercise speech, generate(j) type(jumble)
display j[1]
*@ hyphen
tx token speech, name(w) nolower punct
tx annotate, tokens(w) frame(h) hyphenate
frame h: list token hyphenated if strpos(hyphenated, "-") in 1/40, noobs sep(0)
