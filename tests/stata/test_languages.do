* stop words and stems of other languages; expected stems are those of the Python package snowballstemmer 3.2.1
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str12 language str80 text str80 stems
"german" "Die Häuser der Städte" "haus stadt"
"french" "Les gouvernements sont nationales" "gouvern national"
"spanish" "Las escuelas de los niños" "escuel niñ"
end
generate id = _n
tx set text, id(id)
forvalues i = 1/3 {
    local l = language[`i']
    tx token, name(w) stopwords(`l') language(`l') stem replace
    tx export, tokens(w) generate(out) replace
    assert out == stems in `i'
}
* dictionary words are stemmed the way the tokens were
clear
input str40 text
"Die Häuser und das Haus"
end
generate id = 1
tx set text, id(id)
tx token, name(w) language(german) stem replace
tx kwic "Häusern", tokens(w) frame(k)
frame k: assert _N == 2
capture tx token, name(x) language(klingon)
assert _rc == 198
capture tx token, name(x) language(german) lemma
assert _rc == 601
display "PASS test_languages"
