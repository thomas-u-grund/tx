*@ token
tx webuse inaugural, clear
tx token, name(all)
*@ look
tx export, tokens(all) frame(tok)
frame tok: list in 1/8, noobs
*@ stop
tx token, name(nostop) stopwords(english)
tx dtm, name(a) tokens(all)
tx freq, dtm(a) top(8)
tx dtm, name(b) tokens(nostop)
tx freq, dtm(b) top(8)
*@ stem
tx token, name(st) stopwords(english) stem
tx dtm, name(c) tokens(st)
tx freq, dtm(c) top(8)
*@ ngrams
tx token, name(two) stopwords(english) ngrams(2)
tx dtm, name(d) tokens(two)
tx freq, dtm(d) top(8)
*@ trim
tx dtm, name(e) tokens(st) mindocfreq(5) maxdocprop(.9)
tx freq, dtm(e) top(8)
tx dir
*@ zipf
tx plot zipf, dtm(b)
graph export t03-zipf.svg, replace
*@ tree
tx plot wordtree "we must", tokens(all) depth(4)
graph export t03-tree.svg, replace
