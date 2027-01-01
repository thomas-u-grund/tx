*@ version
tx version
*@ first
tx webuse inaugural, clear
describe, short
list docid year president party in -3/l, noobs
*@ set
tx set speech, id(docid)
*@ stats
tx stats
list president year tx_words tx_sentences tx_flesch in -5/l, noobs abbreviate(14)
*@ webuse
tx webuse
tx webuse reviews, clear
list product stars review in 1/3, noobs string(60)
tx token, name(words)
