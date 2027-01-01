*@ look
tx webuse messages, clear
list id message in 1/6, noobs string(80)
*@ sample
tx gold sample, n(400) generate(gold) seed(1)
tx gold code using coding.html if gold, categories(complaint other) coder(anna) noopen replace
*@ pretend
* The messages are invented and the right answer is known, so we fill it in for the sample.
* With your own texts you code in the browser and use: tx gold import using coding_codes.csv, generate(hand)
generate byte hand = truth if gold
label values hand yesno
*@ train
tx dtm, name(m) stopwords(english) stem
tx train hand if gold, dtm(m) name(c) method(logit) cv(5)
*@ predict
tx predict auto, model(c) dtm(m) probability(p)
tabulate auto truth if !gold
