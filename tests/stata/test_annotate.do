* tx token, lemma; tx language; tx spell; tx tagger and tx annotate
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

* the English tagger of the package txen
set obs 1
generate key = "a"
generate str80 text = "They book a flight, but I read a good book."
tx set text, id(key)
tx token, name(pos) nolower punct
capture tx annotate, tokens(pos) tagger(english) frame(ann)
assert _rc == 601
net install txen, from("`repo'") replace
tx annotate, tokens(pos) tagger(english) frame(ann)
frame ann {
    assert tag[2] == "VERB" & token[2] == "book"
    assert tag[10] == "ADJ" & tag[11] == "NOUN" & token[11] == "book"
}
* parse: the word each word depends on
tx annotate, tokens(pos) parse frame(ann) replace
frame ann {
    assert relation[1] == "nsubj" & head[1] == position[2]  // They depends on book
    assert relation[4] == "obj" & head[4] == position[2]    // flight is what is booked
    count if head == 0
    assert r(N) == 1
    assert (relation == "root") == (head == 0)
}
capture tx annotate, tokens(pos) parse tagger(tiny) frame(x)
assert _rc == 198
* names of people, places and organisations
preserve
clear
set obs 1
generate key = "a"
generate str160 text = "President Barack Obama flew from Washington to London. The United Nations praised Obama's speech."
tx set text, id(key)
tx token, name(n) nolower punct
tx annotate, tokens(n) entities(who) frame(ann) parse replace
assert r(N_entities) >= 4
frame who {
    assert kind == "person" if strpos(name, "Obama")
    assert kind == "place" if inlist(name, "Washington", "London")
    count if name == "United Nations" & kind == "organisation" & words == 2
    assert r(N) == 1
    count if name == "Obama" & words == 1
    assert r(N) == 1
}
frame ann: confirm variable entity relation
* possessive endings, straight and curly: off people, places and abbreviations; kept on names spelled with one
replace text = "The SNP's leader met the BBC’s reporter at McDonald's in London. Later the NHS’s chief and " + ///
    "Barack Obama’s aide spoke to the SNP." in 1
tx set text, id(key)
tx token, name(pos) nolower punct replace
tx annotate, tokens(pos) entities(whose)
frame whose {
    list name kind
    assert !ustrregexm(name, "^(SNP|BBC|NHS|Barack Obama|Obama)['’]s")
    count if inlist(name, "SNP", "BBC", "NHS") & kind == "organisation"
    assert r(N) >= 3
    assert name == "McDonald's" if strpos(name, "McDonald") & kind == "organisation"
}
* a draft law called a Bill is no person; a person called Bill is
replace text = "I support the Bill. Our renters' rights Bill will help, as the Domestic Abuse Bill did. " + ///
    "This Bill's purpose is clear. Yesterday Bill Clinton met Tony Blair, and Bill said that this Bill matters." in 1
tx set text, id(key)
tx token, name(law) nolower punct replace
tx annotate, tokens(law) entities(bills)
frame bills {
    list name kind sentence
    assert !ustrregexm(name, "Bill$") | name == "Bill"
    count if name == "Bill"
    assert r(N) <= 1
    count if name == "Bill Clinton" & kind == "person"
    assert r(N) == 1
    count if name == "Bill" & sentence == 1
    assert r(N) == 0
}
tx annotate, tokens(n) entities(who) replace
capture tx annotate, tokens(n) entities(who) frame(who) replace
assert _rc == 198
restore
tx set text, id(key)
clear

input str4 key str200 text
"en" "The children were running to the mice and the recieve of the goverment was good."
"de" "Die Kinder sind nicht mehr in der Schule und das ist auch gut so."
"fr" "Les enfants sont dans la maison et ils ne veulent pas partir avec nous."
"es" "Los niños están en la casa y no quieren salir con nosotros hoy."
"no" "1234 5678"
end
tx set text, id(key)
tx language, generate(lang) share(sh)
assert lang == key if key != "no"
assert lang == "" if key == "no"
assert r(N) == 5 & r(N_named) == 4

tx token if key == "en", name(w) lemma
tx export, tokens(w) frame(t)
frame t: assert inlist(token, "child", "be", "run", "mouse") if inlist(position, 2, 3, 4, 7)
frame t: assert token[2] == "child" & token[3] == "be"
capture tx token, name(x) lemma stem
assert _rc == 198

tx token if key == "en", name(w2)
tx spell, tokens(w2) frame(s)
assert r(N_unknown) == 2
frame s: assert suggestion == "receive" if word == "recieve"
frame s: assert suggestion == "government" & distance == 1 if word == "goverment"

* a tagger learnt from a few sentences, in CoNLL form
file open f using tiny.conllu, write text replace
forvalues i = 1/30 {
    file write f "# s" _n "1" _tab "The" _tab "the" _tab "DET" _n "2" _tab "dog" _tab "dog" _tab "NOUN" _n ///
        "3" _tab "runs" _tab "run" _tab "VERB" _n "4" _tab "." _tab "." _tab "PUNCT" _n _n
    file write f "1" _tab "A" _tab "a" _tab "DET" _n "2" _tab "cat" _tab "cat" _tab "NOUN" _n ///
        "3" _tab "sleeps" _tab "sleep" _tab "VERB" _n "4" _tab "." _tab "." _tab "PUNCT" _n _n
}
file close f
tx tagger train using tiny.conllu, saving(tiny.txtagger)
assert r(N_sentences) == 60 & r(N_tags) == 4 & r(accuracy) == 1
tx tagger test using tiny.conllu, tagger(tiny.txtagger)
assert r(accuracy) == 1
clear
input str4 key str60 text
"a" "The cat runs. A dog sleeps."
end
tx set text, id(key)
tx token, name(v) nolower punct
tx annotate, tokens(v) tagger(tiny.txtagger) frame(a)
assert r(N) == 8
frame a: assert tag == "NOUN" if inlist(token, "cat", "dog")
frame a: assert lemma == "run" & tag == "VERB" if token == "runs"
frame a: assert sentence == 2 in 5/8
tx annotate, tokens(v) frame(a) replace
frame a: capture confirm variable tag
assert _rc == 111
capture tx tagger train using tiny.conllu
assert _rc == 198
capture tx tagger test using tiny.conllu, tagger(tiny.conllu)
assert _rc == 498

* hyphenation: the breaks TeX makes
clear
input str60 text
"The government considered hyphenation of associates"
end
generate id = _n
tx set text, id(id)
tx token, name(hy) replace
tx annotate, tokens(hy) frame(h) hyphenate
frame h: assert hyphenated[2] == "gov-ern-ment" & hyphenated[4] == "hy-phen-ation"
frame h: assert hyphenated[1] == "the" & hyphenated[6] == "as-so-ciates"
capture tx annotate, tokens(hy) generate(x) hyphenate
assert _rc != 0
display "PASS test_annotate"
