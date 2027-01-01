*@ load
import delimited using paragraphs.csv, clear varnames(1) encoding(utf-8) bindquote(strict)
generate era = cond(year < 1900, 1, cond(year < 1945, 2, 3))
label define era 1 "1789-1899" 2 "1900-1944" 3 "since 1945"
label values era era
tx set paragraph, id(docid)
tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(10) replace
*@ stm
tx stm, dtm(m) k(6) prevalence(i.era) name(s) frame(words) top(6) replace
*@ words
frame words: list topic rank prob frex if rank <= 6, noobs sepby(topic)
*@ read
gsort -topic1
list year paragraph in 1/2, noobs string(90)
*@ effect
tx effect i.era, model(s) topics(1 2)
*@ choose
foreach k in 4 6 10 {
    quietly tx stm, dtm(m) k(`k') generate(t`k'_) heldout
    matrix c = r(coherence)
    mata: st_numscalar("c", mean(st_matrix("c")))
    display "k = `k'   coherence " %8.2f c "   held-out " %8.4f r(heldout)
}
*@ lda
tx lda, dtm(m) k(6) generate(l) frame(lwords) top(6)
*@ ldaalpha
tx lda, dtm(m) k(6) alpha(0.1) generate(l) frame(lwords) top(6) replace
*@ vectors
tx token, name(t) stopwords(english) numbers(drop)
tx vectors, tokens(t) frame(vec) dim(50) window(8) mincount(20)
tx similar war, vectors(vec) top(6)
tx similar peace - war, vectors(vec) top(6)
*@ network
tx dtm, name(speeches) stopwords(english) numbers(drop) stem mindocfreq(40)
tx network, dtm(speeches) words frame(ties)
frame ties: gsort -weight
frame ties: list in 1/8, noobs
*@ statements
import delimited using statements.csv, clear varnames(1)
list in 1/5, noobs
tx discourse, actor(actor) concept(claim) agree(agrees) network(affiliation) frame(positions)
frame positions: list in 1/5, noobs
*@ discourse
tx discourse, actor(actor) concept(claim) agree(agrees) network(subtract) normalize(average) frame(coalitions)
frame coalitions: format weight %6.2f
frame coalitions: gsort -weight
frame coalitions: list, noobs sep(0)
