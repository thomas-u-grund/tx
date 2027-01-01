*@ data
clear
input int docid str120 text
1 "Die Häuser in unserer Straße sind alt, aber schön."
2 "Die Mieten steigen und viele Familien suchen neue Wohnungen."
3 "Unsere Schule braucht ein neues Dach und mehr Lehrer."
4 "Die Lehrer sind gut, aber die Gebäude sind in schlechtem Zustand."
5 "Neue Wohnungen wären wichtiger als ein neuer Parkplatz."
end
tx set text, id(docid)
*@ stem
tx token, name(w) stopwords(german) language(german) stem
tx dtm, name(m) stopwords(german) language(german) stem replace
tx freq, dtm(m) top(6)
*@ lemma
tx token, name(l) language(german) stopwords(german) lemma replace
tx kwic "Haus", tokens(l)
*@ tag
tx token, name(p) language(german) nolower punct replace
tx annotate, tokens(p) tagger(german) frame(words)
frame words: list token tag lemma if docid == 1, noobs sep(0)
*@ nouns
frame words: keep if tag == "NOUN"
frame words: contract lemma
frame words: gsort -_freq lemma
frame words: list in 1/6, noobs
*@ french
clear
input int docid str80 text
1 "Les enfants mangeaient des pommes dans le jardin."
end
tx set text, id(docid)
tx token, name(f) language(french) nolower punct replace
tx annotate, tokens(f) tagger(french) frame(fr) replace
frame fr: list token tag lemma, noobs sep(0)
