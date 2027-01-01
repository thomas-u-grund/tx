*@ version
tx version
*@ load
tx webuse inaugural, clear
describe
*@ look
list docid president party in -6/l, noobs
*@ set
tx set
*@ stats
tx stats, words sentences flesch
list president year tx_words tx_sentences tx_flesch in -6/l, noobs abbreviate(14)
*@ graph
twoway (scatter tx_flesch year), title("Inaugural addresses have become easier to read") ytitle("Flesch reading ease")
graph export t01-flesch.svg, replace
