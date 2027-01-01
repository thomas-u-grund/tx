* A new variable must never remove one whose name it abbreviates.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txllm, from("`repo'") replace

input str60 body byte id
"Taxes are too high. A good plan."     1
"Schools need more spending. Bad."     2
"Taxes are too high. A good plan."     3
"Fine."                                4
end
tx set body, id(id)

* variables whose names begin like the ones the commands are about to make
foreach v in tx_words_old sent_compound_old d_tax_old similar_keep group_keep gold_keep gold_p_keep e10 {
    generate `v' = _n
}
local keep body id tx_words_old sent_compound_old d_tax_old similar_keep group_keep gold_keep gold_p_keep e10

program define intact
    foreach v in `0' {
        confirm variable `v', exact
    }
end

tx stats, words
intact `keep'
tx sentiment
intact `keep'
file open h using d.csv, write replace
file write h "tax,taxes" _n
file close h
tx dict using d.csv, generate(d_)
intact `keep'
tx dtm, name(m)
tx sim, dtm(m) to(1) generate(similar)
intact `keep'
tx dup, generate(group)
intact `keep'
tx gold sample, n(2) generate(gold) seed(1)
intact `keep'
* new names that abbreviate the text variable or the identifier
tx dup, generate(b)
tx sim, dtm(m) to(1) generate(bo)
tx dup, generate(i)
intact `keep' b bo i
tx stats, words generate(bod) replace
intact `keep'

* the variable that identifies the documents is never replaced by a result
tx dtm, name(m) replace
foreach c in "tx language body, generate(id) replace" "tx language body, generate(lg) share(id) replace" ///
    "tx strdist body, to(x) generate(id) replace" "tx normalize body, generate(id) replace" ///
    "tx exercise body, generate(id) replace" "tx exercise body, generate(gaps) key(id) replace" ///
    "tx sim, dtm(m) to(1) generate(id) replace" "tx dup, generate(id) replace" ///
    "tx llm code body, provider(ollama) model(x) codebook(d.csv) categories(a b) generate(id) replace dryrun" ///
    "tx llm extract body, provider(ollama) model(x) codebook(d.csv) fields(x) generate(i) replace dryrun" {
    if strpos(`"`c'"', "extract") {
        rename id i_x
        tx set body, id(i_x)
    }
    capture `c'
    assert _rc == 198
    if strpos(`"`c'"', "extract") {
        rename i_x id
        tx set body, id(id)
    }
    assert id == _n
}
* normalize and exercise with replace removed a variable whose name the new one abbreviates
tx normalize body, generate(b) urls replace
intact `keep' b
tx exercise body, generate(bo) replace
intact `keep' bo

display "PASS test_names"
