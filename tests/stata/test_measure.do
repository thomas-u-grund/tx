* dict, sim, dup.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str80 speech byte id
"Taxes are too high. Lower taxes help the free market."        1
"Taxes are too high. Lower taxes help the free markets."       2
"Schools and hospitals need more public spending."             3
""                                                             4
"Schools and hospitals need more public spending."             5
end
tx set speech, id(id)

file open h using econ.csv, write replace
file write h "category,term,weight" _n "tax,tax*" _n "tax,taxes" _n "market,free market" _n "market,free market*" _n ///
    "market,market" _n "public,public spending,2" _n "public,school?" _n "public,hospitals,-1" _n
file close h

tx dict using econ.csv, generate(d_)
assert "`r(variables)'" == "d_tax d_market d_public"
assert r(N) == 5
assert d_tax[1] == 2 & d_tax[3] == 0 & d_tax[4] == 0
* "free market" counts once, not also as "market"
assert d_market[1] == 1 & d_market[2] == 1
assert d_public[3] == 1 - 1 + 2 & d_public[1] == 0
capture noisily tx dict using econ.csv, generate(d_)
assert _rc == 110
tx dict using econ.csv, generate(d_) proportion replace
assert reldif(d_tax[1], 2 / 10) < 1e-12 & missing(d_tax[4])
tx token, name(t) stopwords(english) stem
tx dict using econ.csv, tokens(t) generate(s_)
assert s_tax[1] == 2 & s_market[2] == 1
capture noisily tx dict using nofile.csv, generate(x_)
assert _rc == 601
file open h using bad.csv, write replace
file write h "onlyonefield" _n
file close h
capture noisily tx dict using bad.csv, generate(x_)
assert _rc == 498

* a phrase with a stop word cannot match text the stop words were taken out of: noted and counted
file open h using phrase.csv, write replace
file write h "category,term" _n "m,help the free market" _n "m,market" _n
file close h
tx dict using phrase.csv, generate(p_)
assert r(N_nomatch) == 0 & p_m[1] == 1
tx dict using phrase.csv, generate(p_) stopwords(english) replace
assert r(N_nomatch) == 1 & p_m[1] == 1
drop p_m

* similarity to one document
tx dtm, name(m)
tx sim, dtm(m) to(1) generate(sim)
assert reldif(sim[1], 1) < 1e-6
* the two differ in one word of ten: taxes counts twice
assert reldif(sim[2], 11 / 12) < 1e-6
assert sim[3] == 0 & missing(sim[4])
tx sim, dtm(m) to(1) generate(sim) measure(jaccard) replace
assert reldif(sim[2], 8 / 10) < 1e-6
capture noisily tx sim, dtm(m) to(99) generate(x)
assert _rc == 111
capture noisily tx sim, dtm(m) generate(x)
assert _rc == 198

* a float identifier is found by the value as typed
preserve
generate float fid = _n + 0.1
tx set speech, id(fid)
tx dtm, name(fm)
tx sim, dtm(fm) to(1.1) generate(f)
assert reldif(f[1], 1) < 1e-6 & reldif(f[2], 11 / 12) < 1e-6
restore

* nearest neighbours
tx sim, dtm(m) frame(n) top(1) min(.5) weighting(tfidf)
frame n {
    assert _N == 4
    assert docid[1] == 1 & other[1] == 2 & rank[1] == 1
    assert docid[3] == 3 & other[3] == 5 & reldif(similarity[3], 1) < 1e-12
}

* max(0) finds the documents at distance zero: here the last two but one, which are the same
foreach m in euclidean manhattan hellinger jensenshannon {
    tx sim, dtm(m) frame(z) measure(`m') max(0) replace
    frame z: assert _N == 2 & docid[1] == 3 & other[1] == 5 & distance[1] == 0 & docid[2] == 5 & distance[2] == 0
}

* near duplicates
tx dup, generate(g) shingle(3) threshold(.7)
assert r(N_groups) == 2 & r(N_duplicated) == 4
assert g[1] == 1 & g[2] == 1 & g[3] == 2 & g[5] == 2 & missing(g[4])
tx dup, generate(g) shingle(3) threshold(1) replace
assert r(N_groups) == 1 & missing(g[1]) & g[3] == 1
capture noisily tx dup, generate(g)
assert _rc == 110
capture noisily tx dup, generate(h) threshold(.2)
assert _rc == 198

* sentiment
clear
set obs 4
gen strL review = ""
replace review = "The acting was great. The plot was terrible." in 1
replace review = "The acting was great." in 2
replace review = "" in 3
replace review = "Not good!!" in 4
tx sentiment review
assert r(N) == 4
assert missing(sent_compound[3]) & sent_compound[2] > 0 & sent_compound[4] < 0
* by default the sentences are scored one by one and averaged
assert sent_compound[1] < sent_compound[2]
assert abs(sent_pos[2] + sent_neu[2] + sent_neg[2] - 1) < 1e-12
local by_sentence = sent_compound[1]
tx sentiment review, whole generate(w_)
assert reldif(w_compound[2], sent_compound[2]) < 1e-12 & w_compound[1] != `by_sentence'
capture noisily tx sentiment review
assert _rc == 110
tx sentiment review if _n == 2, replace
assert missing(sent_compound[4]) & !missing(sent_compound[2])
generate id = _n
tx set review, id(id)
tx sentiment, replace
assert !missing(sent_compound[4])

* further measures, on a text small enough to count by hand
preserve
clear
set obs 2
generate key = string(_n)
generate strL text = "The cat sat on the mat. The dog sat on the elephant." in 1
replace text = "" in 2
tx set text, id(key)
tx stats, words sentences fog lix rix cttr guiraud yulek simpson hapax entropy maas mtld hdd ari
assert tx_words == 12 & tx_sentences == 2 in 1
assert abs(tx_fog - 0.4 * (6 + 100 / 12)) < 1e-4 in 1
assert abs(tx_lix - (6 + 100 / 12)) < 1e-4 & tx_rix == 0.5 in 1
assert abs(tx_guiraud - 7 / sqrt(12)) < 1e-5 & abs(tx_cttr - 7 / sqrt(24)) < 1e-5 in 1
* counts: the 4, sat 2, on 2, cat mat dog elephant 1
assert abs(tx_yulek - 1e4 * (28 - 12) / 144) < 1e-2 & abs(tx_simpson - 16 / 132) < 1e-6 in 1
assert tx_hapax == 4 & missing(tx_hdd) & missing(tx_fog[2]) in 1
restore

* nested categories
clear
input str60 text
"taxes and trade and tariffs"
"the army and taxes"
end
generate id = _n
tx set text, id(id)
file open h using nest.csv, write replace
file write h "category,term" _n "economy/tax,tax*" _n "economy/trade,trade" _n "economy/trade,tariffs" _n "economy,tariffs" _n "war/army,army" _n
file close h
tx dict using nest.csv, generate(d_)
assert d_economy[1] == 3 & d_economy_tax[1] == 1 & d_economy_trade[1] == 2 & d_war_army[1] == 0
assert d_economy[2] == 1 & d_war[2] == 1 & d_war_army[2] == 1
tx dict using nest.csv, generate(top_) levels(1)
assert top_economy[1] == 3 & top_war[2] == 1
capture confirm variable top_economy_tax
assert _rc

* keyword phrases (RAKE): a word scores the words it stood next to over its occurrences
clear
input str80 text
"the deep blue sea and the deep blue sky"
"deep water, blue sea of the north"
end
generate id = _n
tx set text, id(id)
tx summarize, keywords frame(kw)
assert r(N_keywords) == 0
tx summarize, keywords frame(kw) maxwords(3) mincount(1) replace
* deep: (2 + 2 + 1) / 3, blue: (2 + 2 + 1) / 3, sea: (2 + 1) / 2
frame kw: assert abs(score - (5/3 + 5/3 + 3/2)) < 1e-9 if keyword == "deep blue sea"
capture tx summarize, maxwords(3) frame(kw) replace
assert _rc == 198

* syllables and readability are English only: missing for other scripts, not a number that means nothing
clear
set obs 4
generate key = _n
generate text = "The cat sat on the mat. It was happy." in 1
replace text = "Кошка сидела на коврике. Она была довольна." in 2
replace text = "我们今天很高兴。天气很好。" in 3
replace text = "He said no. Then he left." in 4
tx set text, id(key)
tx stats, words sentences syllables flesch fk fog smog lix
assert r(N_nonlatin) == 2
* 9 one-syllable words in 2 sentences, one of two syllables: flesch = 206.835 - 1.015 * 9 / 2 - 84.6 * 10 / 9
assert tx_syllables[1] == 10
assert reldif(tx_flesch[1], 206.835 - 1.015 * 4.5 - 84.6 * 10 / 9) < 1e-5
assert tx_words[2] == 7 & tx_sentences[2] == 2
foreach v in syllables flesch fk fog smog lix {
    assert missing(tx_`v') if inlist(key, 2, 3)
    assert !missing(tx_`v') if inlist(key, 1, 4)
}
assert tx_sentences[4] == 2

* every statistic at once: plugin call takes only so many words
file open h using fam.txt, write replace
file write h "the cat sat on mat" _n
file close h
tx stats, words sentences syllables flesch fk ttr mattr(10) fog smog ari coleman lix rix forcast cttr herdan guiraud maas ///
    yulek simpson hapax entropy mtld hdd msttr(10) familiar(fam.txt) measures(coleman1 coleman2 clecp clgrade dbryan1 ///
    dbryan2 dickes elf farr fleschpsk fogpsk fognri forcastrgl fucks linsear nws nws2 nws3 nws4 smogc smogsimple smogde ///
    strain wheeler sentencelength wordlength wordsyllables uber summer yulei vm dalechall dalechallold dalechallpsk spache ///
    spacheold) generate(all_)
assert !missing(all_spacheold[1]) & all_words[1] == 9
assert all_syllables[1] == tx_syllables[1] & all_sentences[1] == 2

display "PASS test_measure"
