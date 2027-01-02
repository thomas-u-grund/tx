* every example of the help files that needs nothing but tx and txdata; written by tools/make_help.py
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txdata, from("`repo'/txdata") replace
local failed

* analogy
frame reset
capture tx drop _all
clear all

* annotate
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' annotate

* assoc
frame reset
capture tx drop _all
clear all
capture noisily tx webuse residents, clear
if _rc local failed `failed' assoc
capture noisily tx dtm, name(m) stopwords(english) replace
if _rc local failed `failed' assoc
capture noisily tx assoc, dtm(m) support(.05) confidence(.6) frame(rules) replace
if _rc local failed `failed' assoc
capture noisily frame rules: list in 1/10
if _rc local failed `failed' assoc

* blockmodel
frame reset
capture tx drop _all
clear all
capture noisily tx webuse statements, clear
if _rc local failed `failed' blockmodel
capture noisily tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace
if _rc local failed `failed' blockmodel
capture noisily frame ties: tx blockmodel from to, k(3) frame(nodes) undirected replace
if _rc local failed `failed' blockmodel

* ca
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' ca
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' ca
capture noisily tx ca, dtm(m) frame(words) replace
if _rc local failed `failed' ca
capture noisily tx plot ca, frame(words) label(president)
if _rc local failed `failed' ca

* classify
frame reset
capture tx drop _all
clear all

* coherence
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' coherence
capture noisily tx token, name(w) stopwords(english) replace
if _rc local failed `failed' coherence
capture noisily tx vectors, tokens(w) frame(v) replace
if _rc local failed `failed' coherence
capture noisily tx coherence, vectors(v) generate(coh) replace
if _rc local failed `failed' coherence
capture noisily list president year coh in -5/l
if _rc local failed `failed' coherence

* collocations
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' collocations
capture noisily tx token, name(w) replace
if _rc local failed `failed' collocations
capture noisily tx collocations, tokens(w) mincount(20) top(15)
if _rc local failed `failed' collocations

* compose
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' compose
capture noisily tx token, name(w) stopwords(english) replace
if _rc local failed `failed' compose
capture noisily tx vectors, tokens(w) frame(v) replace
if _rc local failed `failed' compose
capture noisily tx compose american people, vectors(v)
if _rc local failed `failed' compose
capture noisily tx compose american people, vectors(v) method(predication)
if _rc local failed `failed' compose

* describe
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' describe
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' describe
capture noisily tx describe m
if _rc local failed `failed' describe

* dict
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' dict

* dictlearn
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' dictlearn
capture noisily tx dtm, name(m) stopwords(english) stem replace
if _rc local failed `failed' dictlearn
capture noisily tx dictlearn truth, dtm(m) logit saving(complaint_words.tsv) replace
if _rc local failed `failed' dictlearn
capture noisily tx dict using complaint_words.tsv, generate(d_) proportion replace
if _rc local failed `failed' dictlearn

* dir
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' dir
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' dir
capture noisily tx dir
if _rc local failed `failed' dir

* discourse
frame reset
capture tx drop _all
clear all
capture noisily tx webuse statements, clear
if _rc local failed `failed' discourse
capture noisily tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace
if _rc local failed `failed' discourse
capture noisily frame ties: list in 1/10
if _rc local failed `failed' discourse

* drop
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' drop
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' drop
capture noisily tx drop m
if _rc local failed `failed' drop

* dsl
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' dsl
capture noisily tx gold sample, n(300) generate(gold) seed(1)
if _rc local failed `failed' dsl
capture noisily generate hand = truth if gold
if _rc local failed `failed' dsl
capture noisily generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0
if _rc local failed `failed' dsl
capture noisily tx dsl regress auto premium months, gold(hand)
if _rc local failed `failed' dsl

* dtm
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' dtm
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' dtm
capture noisily tx dtm, name(rare) mindocfreq(5) maxdocprop(.8) replace
if _rc local failed `failed' dtm

* dup
frame reset
capture tx drop _all
clear all
capture noisily tx webuse comments, clear
if _rc local failed `failed' dup
capture noisily tx dup, generate(copy) threshold(.7) replace
if _rc local failed `failed' dup
capture noisily list copy comment, sepby(copy)
if _rc local failed `failed' dup

* effect
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' effect
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' effect
capture noisily tx stm, dtm(m) k(5) prevalence(c.year) name(s) replace
if _rc local failed `failed' effect
capture noisily tx effect c.year, model(s)
if _rc local failed `failed' effect

* embed
frame reset
capture tx drop _all
clear all

* embedreg
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' embedreg
capture noisily tx token, name(w) stopwords(english) replace
if _rc local failed `failed' embedreg
capture noisily tx vectors, tokens(w) frame(v) replace
if _rc local failed `failed' embedreg
capture noisily generate modern = year >= 1945
if _rc local failed `failed' embedreg
capture noisily tx embedreg government, tokens(w) vectors(v) by(modern) frame(near) replace
if _rc local failed `failed' embedreg
capture noisily frame near: list, sepby(at)
if _rc local failed `failed' embedreg

* exercise
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' exercise
capture noisily tx reshape, unit(paragraph) frame(parts) replace
if _rc local failed `failed' exercise
capture noisily frame parts: tx exercise speech in 2, type(ctest) generate(test) key(answers)
if _rc local failed `failed' exercise
capture noisily frame parts: list test answers in 2
if _rc local failed `failed' exercise

* explain
frame reset
capture tx drop _all
clear all

* export
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' export
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' export
capture noisily tx export, dtm(m) frame(cells) replace
if _rc local failed `failed' export
capture noisily frame cells: list in 1/10
if _rc local failed `failed' export
capture noisily tx token, name(w) stopwords(english) replace
if _rc local failed `failed' export
capture noisily tx export, tokens(w) generate(clean) replace
if _rc local failed `failed' export
capture noisily tx dtm, name(few) stopwords(english) maxterms(20) replace
if _rc local failed `failed' export
capture noisily tx export, dtm(few) variables(n_) replace
if _rc local failed `failed' export

* find
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' find
capture noisily tx find "freedom" "liberty", generate(f)
if _rc local failed `failed' find
capture noisily tx find "nuclear *", frame(m) replace
if _rc local failed `failed' find
capture noisily frame m: list docid match in 1/8
if _rc local failed `failed' find

* finetune
frame reset
capture tx drop _all
clear all

* freq
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' freq
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' freq
capture noisily tx freq, dtm(m) top(20)
if _rc local failed `failed' freq
capture noisily tx freq, dtm(m) by(party) top(5)
if _rc local failed `failed' freq

* geocode
frame reset
capture tx drop _all
clear all

* gleanly
frame reset
capture tx drop _all
clear all

* gold
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' gold
capture noisily tx gold sample, n(100) generate(gold) seed(1) replace
if _rc local failed `failed' gold

* hlda
frame reset
capture tx drop _all
clear all
capture noisily tx webuse residents, clear
if _rc local failed `failed' hlda
capture noisily tx dtm, name(m) stopwords(english) replace
if _rc local failed `failed' hlda
capture noisily tx hlda, dtm(m) frame(tree) depth(3) replace
if _rc local failed `failed' hlda
capture noisily frame tree: list in 1/15, sepby(level)
if _rc local failed `failed' hlda

* import
frame reset
capture tx drop _all
clear all

* install
frame reset
capture tx drop _all
clear all

* keyness
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' keyness
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' keyness
capture noisily tx keyness, dtm(m) by(party) target("Democratic") reference("Republican") frame(k) replace
if _rc local failed `failed' keyness
capture noisily tx plot keyness, frame(k)
if _rc local failed `failed' keyness
capture noisily tx token, name(w) replace
if _rc local failed `failed' keyness
capture noisily tx kwic "democracy", tokens(w) top(5)
if _rc local failed `failed' keyness

* kwic
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' kwic
capture noisily tx token, name(w) replace
if _rc local failed `failed' kwic
capture noisily tx kwic "freedom", tokens(w) top(10)
if _rc local failed `failed' kwic

* language
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' language
capture noisily tx language, generate(lang) share(sh) replace
if _rc local failed `failed' language
capture noisily tabulate lang
if _rc local failed `failed' language

* lda
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' lda
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' lda
capture noisily tx lda, dtm(m) k(6) frame(words) replace
if _rc local failed `failed' lda
capture noisily frame words: list if rank <= 5, sepby(topic)
if _rc local failed `failed' lda

* llm
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' llm

* lsa
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' lsa
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' lsa
capture noisily tx lsa, dtm(m) dim(10) frame(words) replace
if _rc local failed `failed' lsa

* map
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' map
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' map
capture noisily tx lsa, dtm(m) dim(10) generate(d) replace
if _rc local failed `failed' map
capture noisily tx map d1-d10, generate(x y) method(tsne) perplexity(10) replace
if _rc local failed `failed' map
capture noisily tx plot map x y, over(party)
if _rc local failed `failed' map

* menu
frame reset
capture tx drop _all
clear all

* network
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' network
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' network
capture noisily tx network, dtm(m) frame(ties) replace
if _rc local failed `failed' network
capture noisily frame ties: list in 1/10
if _rc local failed `failed' network

* newdocs
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' newdocs
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' newdocs
capture noisily tx stm if year < 1990, dtm(m) k(5) name(s) replace
if _rc local failed `failed' newdocs
capture noisily tx newdocs if year >= 1990, model(s) dtm(m) generate(new) replace
if _rc local failed `failed' newdocs

* normalize
frame reset
capture tx drop _all
clear all
capture noisily clear
if _rc local failed `failed' normalize
capture noisily set obs 2
if _rc local failed `failed' normalize
capture noisily generate str80 text = cond(_n == 1, "sooooo good :) #win", "OMG that was bad :( lol")
if _rc local failed `failed' normalize
capture noisily tx normalize text, generate(clean) replace
if _rc local failed `failed' normalize
capture noisily list text clean
if _rc local failed `failed' normalize

* nubbi
frame reset
capture tx drop _all
clear all

* permtest
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' permtest
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' permtest
capture noisily generate after1945 = year >= 1945
if _rc local failed `failed' permtest
capture noisily tx permtest after1945, dtm(m) k(4) reps(20)
if _rc local failed `failed' permtest

* plot
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' plot
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' plot
capture noisily tx plot cloud, dtm(m) top(80) vertical(30)
if _rc local failed `failed' plot
capture noisily generate era = year < 1900
if _rc local failed `failed' plot
capture noisily tx plot cloud, dtm(m) by(era) top(90)
if _rc local failed `failed' plot
capture noisily tx plot zipf, dtm(m)
if _rc local failed `failed' plot
capture noisily tx token, name(w) replace
if _rc local failed `failed' plot
capture noisily tx plot dispersion "war" "peace" if year >= 1945, tokens(w)
if _rc local failed `failed' plot
capture noisily tx plot wordtree "we must", tokens(w) depth(5)
if _rc local failed `failed' plot

* ppi
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' ppi
capture noisily tx gold sample, n(300) generate(gold) seed(1)
if _rc local failed `failed' ppi
capture noisily generate hand = truth if gold
if _rc local failed `failed' ppi
capture noisily generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0
if _rc local failed `failed' ppi
capture noisily tx ppi regress auto premium months, gold(hand)
if _rc local failed `failed' ppi

* predict
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' predict
capture noisily tx dtm, name(m) stopwords(english) stem replace
if _rc local failed `failed' predict
capture noisily generate hand = truth if _n <= 500
if _rc local failed `failed' predict
capture noisily tx train hand, dtm(m) name(c) replace
if _rc local failed `failed' predict
capture noisily tx predict auto, model(c) dtm(m)
if _rc local failed `failed' predict
capture noisily tabulate auto truth
if _rc local failed `failed' predict

* reshape
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' reshape
capture noisily tx reshape, unit(sentence) frame(s) replace
if _rc local failed `failed' reshape
capture noisily frame s: describe
if _rc local failed `failed' reshape

* reuse
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' reuse
capture noisily tx token, name(t) replace
if _rc local failed `failed' reuse
capture noisily tx reuse, tokens(t) frame(same) minimum(10) replace
if _rc local failed `failed' reuse
capture noisily frame same: list id1 id2 matched passage1 in 1/5
if _rc local failed `failed' reuse

* rtm
frame reset
capture tx drop _all
clear all

* save
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' save
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' save
capture noisily tx save mywork, data replace
if _rc local failed `failed' save

* scale
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' scale
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) replace
if _rc local failed `failed' scale
capture noisily tx scale if year >= 1945, dtm(m) generate(pos) se(pos_se) replace
if _rc local failed `failed' scale
capture noisily tx plot scale pos if year >= 1945, se(pos_se) label(docid)
if _rc local failed `failed' scale
capture noisily tx scale, dtm(m) high(good great prosperity) low(bad war danger) dim(50) generate(tone) replace
if _rc local failed `failed' scale

* searchk
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' searchk
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' searchk
capture noisily tx searchk, dtm(m) k(3 5 7) frame(fits) replace
if _rc local failed `failed' searchk
capture noisily tx plot searchk, frame(fits)
if _rc local failed `failed' searchk

* sentiment
frame reset
capture tx drop _all
clear all
capture noisily tx webuse reviews, clear
if _rc local failed `failed' sentiment
capture noisily tx sentiment, replace
if _rc local failed `failed' sentiment
capture noisily list stars sent_compound review in 1/5
if _rc local failed `failed' sentiment

* set
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' set
capture noisily tx set speech, id(docid)
if _rc local failed `failed' set
capture noisily tx set
if _rc local failed `failed' set

* setup
frame reset
capture tx drop _all
clear all

* sim
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' sim
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' sim
capture noisily tx sim, dtm(m) to("2021-Biden") weighting(tfidf) generate(like) replace
if _rc local failed `failed' sim
capture noisily gsort -like
if _rc local failed `failed' sim
capture noisily list docid like in 1/5
if _rc local failed `failed' sim
capture noisily tx sim, dtm(m) frame(near) top(3) weighting(tfidf) replace
if _rc local failed `failed' sim

* similar
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' similar
capture noisily tx token, name(w) stopwords(english) replace
if _rc local failed `failed' similar
capture noisily tx vectors, tokens(w) frame(v) replace
if _rc local failed `failed' similar
capture noisily tx similar government, vectors(v) top(8) mincount(50)
if _rc local failed `failed' similar
capture noisily tx similar peace - war, vectors(v) mincount(50)
if _rc local failed `failed' similar

* spell
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' spell
capture noisily tx token, name(w) replace
if _rc local failed `failed' spell
capture noisily tx spell, tokens(w) frame(spell) maxcount(2) replace
if _rc local failed `failed' spell
capture noisily frame spell: list in 1/10
if _rc local failed `failed' spell

* stats
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' stats
capture noisily tx stats, words sentences flesch replace
if _rc local failed `failed' stats
capture noisily list president year tx_words tx_sentences tx_flesch in -5/l
if _rc local failed `failed' stats

* stm
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' stm
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' stm
capture noisily tx stm, dtm(m) k(5) prevalence(c.year) name(s) frame(words) replace
if _rc local failed `failed' stm
capture noisily frame words: list if rank <= 5, sepby(topic)
if _rc local failed `failed' stm

* strdist
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' strdist
capture noisily tx strdist president party, method(lv) generate(d)
if _rc local failed `failed' strdist
capture noisily tx strdist president, to(Washingten) generate(s) similarity
if _rc local failed `failed' strdist
capture noisily list president d s in 1/5
if _rc local failed `failed' strdist

* summarize
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' summarize
capture noisily tx summarize, sentences(2) generate(short) replace
if _rc local failed `failed' summarize
capture noisily list president year short in -2/l
if _rc local failed `failed' summarize

* tagger
frame reset
capture tx drop _all
clear all

* token
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' token
capture noisily tx token, name(words) stopwords(english) stem replace
if _rc local failed `failed' token

* topics
frame reset
capture tx drop _all
clear all
capture noisily tx webuse residents, clear
if _rc local failed `failed' topics

* train
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' train
capture noisily tx dtm, name(m) stopwords(english) stem replace
if _rc local failed `failed' train
capture noisily generate hand = truth if _n <= 500
if _rc local failed `failed' train
capture noisily tx train hand, dtm(m) name(c) method(logit) cv(5) replace
if _rc local failed `failed' train

* use
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' use
capture noisily tx dtm, name(m) stopwords(english) numbers(drop) stem replace
if _rc local failed `failed' use
capture noisily tx save mywork, data replace
if _rc local failed `failed' use
capture noisily tx drop _all
if _rc local failed `failed' use
capture noisily tx use mywork, clear
if _rc local failed `failed' use

* validate
frame reset
capture tx drop _all
clear all
capture noisily tx webuse messages, clear
if _rc local failed `failed' validate
capture noisily tx gold sample, n(300) generate(gold) seed(1)
if _rc local failed `failed' validate
capture noisily generate hand = truth if gold
if _rc local failed `failed' validate
capture noisily generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0
if _rc local failed `failed' validate
capture noisily tx validate auto hand if gold, probability(gold_p)
if _rc local failed `failed' validate

* vectors
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' vectors
capture noisily tx token, name(w) stopwords(english) replace
if _rc local failed `failed' vectors
capture noisily tx vectors, tokens(w) frame(v) replace
if _rc local failed `failed' vectors
capture noisily tx similar freedom, vectors(v) top(8)
if _rc local failed `failed' vectors

* version
frame reset
capture tx drop _all
clear all
capture noisily tx version
if _rc local failed `failed' version

* view
frame reset
capture tx drop _all
clear all
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' view
capture noisily tx view speech, show(year president)
if _rc local failed `failed' view

* webuse
frame reset
capture tx drop _all
clear all
capture noisily tx webuse
if _rc local failed `failed' webuse
capture noisily tx webuse inaugural, clear
if _rc local failed `failed' webuse

local failed : list uniq failed
display "failed: `failed'"
assert "`failed'" == ""
display "PASS test_examples"
