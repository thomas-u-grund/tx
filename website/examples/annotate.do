*@ load
import delimited using comments.csv, clear varnames(1) encoding(utf-8) bindquote(strict)
tx set comment, id(id)
*@ lemma
tx dtm, name(m) lemma stopwords(english)
tx freq, dtm(m) top(8) frame(f)
frame f: list in 1/8, noobs
*@ language
tx language, generate(lang) share(sh)
tabulate lang, missing
*@ annotate
tx token, name(plain)
tx annotate, tokens(plain) frame(tokens)
frame tokens: list docid position token lemma in 1/10, noobs
*@ tagger
import delimited using comments.csv, clear varnames(1) encoding(utf-8) bindquote(strict)
tx set comment, id(id)
tx token, name(words) nolower punct
tx annotate, tokens(words) tagger(english) frame(ann)
frame ann: list docid sentence position token tag lemma in 1/14, noobs sepby(docid sentence)
*@ tagcount
frame ann: tabulate tag, sort
*@ tagnouns
frame copy ann nouns
frame nouns {
    keep if tag == "NOUN"
    contract lemma, freq(times)
    gsort -times lemma
    list in 1/8, noobs
}
*@ tagdoc
frame copy ann adj
frame adj {
    generate byte adjective = tag == "ADJ"
    generate byte word = !inlist(tag, "PUNCT", "SYM")
    collapse (sum) adjective word, by(docid)
    generate share = adjective / word
    format share %4.2f
    list in 1/5, noobs
}
*@ spell
clear
input str2 id str80 answer
"a" "The goverment should seperate these two departments."
"b" "I did not recieve any answer untill Friday."
end
tx set answer, id(id)
tx token, name(typed)
tx spell, tokens(typed) frame(slips)
frame slips: list word count suggestion distance, noobs
