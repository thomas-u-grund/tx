*@ import
tx import "letters", clear
list, noobs
tx set text, id(filename)
*@ token
tx token, name(plain)
tx token, name(clean) stopwords(english) stem
*@ tokens_look
tx export, tokens(plain) frame(a)
tx export, tokens(clean) frame(b)
frame a: list if docid == "anna.txt", noobs sep(0)
frame b: list docid position token if docid == "anna.txt", noobs sep(0)
*@ ngrams
tx token, name(pairs) ngrams(1 2)
tx export, tokens(pairs) frame(c)
frame c: list position token in 1/9, noobs sep(0)
*@ reshape
tx reshape, unit(sentence) frame(sentences) replace
frame sentences: list unit text in 1/5, noobs string(70) sep(0)
*@ pdf
tx import "minutes", pattern("*.pdf") clear
replace text = subinstr(text, char(10), " ", .)
list, noobs string(80)
*@ jsonl
type answers.jsonl
tx import answers.jsonl, clear
list, noobs string(60)
*@ dtm
tx webuse inaugural, clear
tx set speech, id(docid)
tx dtm, name(full)
tx dtm, name(m) stopwords(english) stem mindocfreq(3) maxdocprop(.9)
*@ export
tx export, dtm(m) frame(cells)
frame cells: list in 1/6, noobs
*@ manage
tx dir
tx describe m
tx save corpus, objects(m) replace
tx drop _all
tx dir
tx use corpus
