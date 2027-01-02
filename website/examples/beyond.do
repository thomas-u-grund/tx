*@ load
import delimited using paragraphs.csv, clear varnames(1) encoding(utf-8) bindquote(strict)
generate byte modern = year >= 1945
label define modern 0 "before 1945" 1 "since 1945"
label values modern modern
tx set paragraph, id(docid)
tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(10) replace
*@ searchk
tx searchk, dtm(m) k(4 6 8)
*@ content
tx stm, dtm(m) k(6) content(modern) frame(words) top(6)
frame words: list group topic rank prob if topic == 1, noobs sepby(group)
*@ gibbs
tx lda, dtm(m) k(6) method(gibbs) stability(3) generate(g) name(gm)
*@ newdocs
tx dtm if year < 1945, name(old) stopwords(english) numbers(drop) mindocfreq(10)
tx stm if year < 1945, dtm(old) k(6) name(before) generate(b)
tx newdocs if year >= 1945, model(before) dtm(m) generate(after)
*@ hlda
tx hlda, dtm(m) frame(tree) depth(3) top(6)
frame tree: list node parent level documents words if documents >= 100, noobs
*@ lsa
tx lsa, dtm(m) dim(50) frame(lsawords)
*@ ca
tx ca, dtm(m) frame(cawords) principal replace generate(axis)
*@ summarize
tx summarize if year == 1961, sentences(1) generate(key)
keep if year == 1961
list key in 1/5, noobs string(90)
