*@ machine
tx webuse messages, clear
generate byte auto = 0
foreach w in refund broken crash terrible useless angry {
    replace auto = 1 if strpos(lower(message), "`w'")
}
*@ sample
tx gold sample, n(300) generate(gold) seed(1)
generate byte hand = truth if gold
*@ validate
tx validate auto hand if gold, probability(gold_p)
*@ groups
tx validate auto hand if gold & premium == 0
tx validate auto hand if gold & premium == 1
*@ naive
regress auto premium, vce(robust)
*@ dsl
tx dsl regress auto premium, gold(hand)
*@ truth
regress truth premium, vce(robust)
*@ ppi
tx ppi regress auto premium, gold(hand) nocompare
*@ logit
tx dsl logit auto premium, gold(hand) nocompare
margins, dydx(premium)
*@ train
tx dtm, name(m) stopwords(english) stem
tx train hand, dtm(m) name(clf) method(logit) cv(10)
tx predict auto2, model(clf) dtm(m)
*@ better
tx validate auto2 truth if !gold & premium
regress auto2 premium, vce(robust)
*@ learned
tx dictlearn hand, dtm(m) saving(learned.csv) logit category(complaint) replace
local constant = r(constant)
tx dict using learned.csv, generate(learn_) proportion
generate byte auto4 = learn_complaint + `constant' > 0
tx validate auto4 truth if !gold & premium
*@ compare
* all four measures on the same 1,700 messages, none of which was hand coded
tx validate auto truth if !gold & premium
regress auto premium if !gold, vce(robust)
regress auto2 premium if !gold, vce(robust)
regress auto4 premium if !gold, vce(robust)
regress truth premium if !gold, vce(robust)
*@ embed
* needs the package txnn and the model file minilm.gguf (see the page on local AI models)
tx embed message, model(minilm.gguf) generate(e) maxlength(256)
quietly elasticnet logit hand e*, alpha(0) rseed(1)
predict p, pr
generate byte auto5 = p > .5
tx validate auto5 truth if !gold & premium
regress auto5 premium if !gold, vce(robust)
