*@ load
import delimited using messages.csv, clear varnames(1) encoding(utf-8) bindquote(strict)
tx set message, id(id)
generate byte complaint = truth if id <= 300
label define c 0 "other" 1 "complaint"
label values complaint c
tx dtm, name(all) numbers(drop)
tx dtm if id <= 300, name(coded) numbers(drop)
*@ train
tx train complaint, dtm(coded) name(nb) cv(10)
*@ compare
tx train complaint, dtm(coded) name(model) method(logit) weighting(tfidf) unit lambda(.01 .1 1) cv(10) frame(weights)
*@ words
frame weights: gsort -weight
frame weights: list term weight in 1/6, noobs
frame weights: list term weight in -6/l, noobs
*@ predict
tx predict auto, model(model) dtm(all) probability(p)
tx validate auto truth if id > 300
*@ dictlearn
generate byte coded_complaint = complaint
tx dictlearn coded_complaint, dtm(coded) saving(complaint_words.tsv) logit
*@ assoc
tx assoc, dtm(all) support(.03) confidence(.9) maxlength(2) frame(rules)
frame rules: list lhs rhs support confidence lift in 1/6, noobs
