* topics. The argument checks always run; the rest needs the all-MiniLM-L6-v2 model in GGUF form, at the path in the
* environment variable TX_TEST_MODEL, and the txnn plugin.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 120
generate id = _n
generate str200 body = ""
* 40 different sentences on each of three subjects
local who0 "The striker|Our goalkeeper|The young defender|Their captain|The home side"
local did0 "scored a late goal|saved a penalty kick|won the football match|missed an open shot|got a red card"
local end0 "in the second half|before a full stadium|in the cup final|against their rivals|at the end of the season|under the new coach|after extra time|in the league"
local who1 "The chef|My grandmother|This recipe|The baker|Our kitchen"
local did1 "bakes a chocolate cake|mixes flour and butter|roasts fresh vegetables|simmers a tomato sauce|kneads the bread dough"
local end1 "in a hot oven|for dinner tonight|with garlic and basil|over a low heat|for about an hour|with a pinch of salt|before serving it|on Sunday morning"
local who2 "The central bank|The finance ministry|A leading economist|The stock market|The government"
local did2 "raised interest rates|warned of rising inflation|cut the growth forecast|reported higher unemployment|defended the new budget"
local end2 "for this quarter|as prices climbed|amid fears of recession|in its monthly report|to protect the currency|while investors sold shares|after weak trade figures|on Tuesday"
forvalues i = 1/120 {
    local s = mod(`i', 3)
    local j = int((`i' - 1) / 3)
    local a : word `=mod(`j', 5) + 1' of `=subinstr(`""`who`s''""', "|", `"" ""', .)'
    local b : word `=mod(int(`j' / 5) + `j', 5) + 1' of `=subinstr(`""`did`s''""', "|", `"" ""', .)'
    local c : word `=mod(`j', 8) + 1' of `=subinstr(`""`end`s''""', "|", `"" ""', .)'
    quietly replace body = "`a' `b' `c'." in `i'
}
quietly duplicates report body
assert r(unique_value) == 120
tx set body, id(id)

capture noisily tx topics, generate(t)
assert _rc == 198
capture noisily tx topics, generate(t) emb(v) model(x)
assert _rc == 198
capture noisily tx topics, generate(t) emb(v) k(1)
assert _rc == 198
capture noisily tx topics, generate(t) emb(nothing)
assert _rc != 0
capture confirm variable t
assert _rc != 0

local model : environment TX_TEST_MODEL
if `"`model'"' == "" {
    display "model not given: only the argument checks ran"
    display "PASS test_topics"
    exit
}

net install txnn, from("`repo'") replace
tx embed, model(`"`model'"') name(v)
* the record of the vectors: the model file and its checksum, the options in force
tx describe v
assert "`r(kind)'" == "emb" & r(N_truncated) == 0 & r(N_docs) == _N
assert substr("`r(model_checksum)'", 1, 7) == "sha256:" & strlen("`r(model_checksum)'") == 71
assert strpos(`"`r(effective)'"', "truncation=warn") & strpos(`"`r(effective)'"', "model_limit=")
assert strpos(`"`r(model)'"', ".gguf")
tx topics, emb(v) generate(t) strength(s) frame(words) stability(2)
assert r(N) == 120 & r(N_topics) == 3 & r(N_none) == 0 & r(stability) > 0.5 & r(stability) <= 1
* one topic per subject
bysort t (id): assert mod(id, 3) == mod(id[1], 3)
sort id
assert inrange(s, 0.3, 1.000001)
assert "`: value label t'" == "t"
assert strpos("`: label t 1'", "1: ") == 1
frame words: assert _N == 30
frame words: assert rank[1] == 1 & topic[1] == 1 & n[1] == 40 & score[1] >= score[2]

capture noisily tx topics, emb(v) generate(t)
assert _rc == 110
capture noisily tx topics, emb(v) generate(t2) frame(words)
assert _rc == 110
capture confirm variable t2
assert _rc != 0
* the number of topics given, from a model name, and part of the data
tx topics if id <= 90, model(`"`model'"') generate(t) k(3) replace
assert r(N) == 90 & r(N_topics) == 3
assert missing(t) if id > 90
assert !missing(t) if id <= 90
* a new variable whose name abbreviates another must not drop it
generate keepme = 1
tx topics, emb(v) generate(keep) k(2) replace
confirm variable keepme keep, exact
* the text changed since the vectors were made
replace body = "something else" in 5
capture noisily tx topics, emb(v) generate(t3)
assert _rc == 459

* token options for the words of the topics, as in tx token
tx set body, id(id)
tx embed, model(`"`model'"') name(v) replace
tx topics, emb(v) generate(t4) frame(w4) drop(the bank) lemma minlength(4) k(3) replace
frame w4: assert !inlist(term, "the", "bank") & strlen(term) >= 4

* truncation(): documents longer than maxlength() are cut with a warning, refused, or cut silently
capture noisily tx embed, model(`"`model'"') generate(e) truncation(no)
assert _rc == 198
capture noisily tx embed, model(`"`model'"') name(v) generate(e) maxlength(8) truncation(error) replace
assert _rc == 498
capture confirm variable e1
assert _rc == 111
capture noisily tx embed, model(`"`model'"') name(new) maxlength(8) truncation(error)
assert _rc == 498
capture noisily tx topics, emb(new) generate(t5)
assert _rc == 111
log using cut.log, text replace name(cut)
quietly tx embed, model(`"`model'"') generate(e) maxlength(8)
local cut = r(N_truncated)
assert `cut' > 100 & r(N) == 120
log close cut
mata: assert(any(strpos(cat("cut.log"), "warning: `cut' of 120 documents")))
log using cut.log, text replace name(cut)
tx embed, model(`"`model'"') generate(e) maxlength(8) truncation(allow) replace
assert r(N_truncated) == `cut'
log close cut
mata: assert(!any(strpos(cat("cut.log"), "warning:")))
confirm variable e1
* with truncation(error) a text that fits is embedded as usual, under a name too
tx embed, model(`"`model'"') name(new) truncation(error)
assert r(N_truncated) == 0
tx topics, emb(new) generate(t5) k(3)
* truncation(split): a short document gets the vector it always got; a long one the average of its pieces, by length
preserve
clear
input str200 text int id
"the cat sat on the mat and the dog ran"  1
"the cat sat on"                          2
"the mat and the"                         3
"dog ran"                                 4
end
tx set text, id(id)
tx embed, model(`"`model'"') generate(w) cpu
tx embed, model(`"`model'"') generate(s) truncation(split) cpu
assert r(N_split) == 0 & r(N_truncated) == 0
foreach k of numlist 1/384 {
    assert s`k' == w`k'
}
* pieces of 4 words (maxlength() counts the two marks at the ends)
tx embed in 1, model(`"`model'"') generate(p) maxlength(6) truncation(split) cpu replace
assert r(N_split) == 1 & r(N_truncated) == 0
generate double length = 0
foreach k of numlist 1/384 {
    generate double m`k' = 4 * w`k'[2] + 4 * w`k'[3] + 2 * w`k'[4] in 1
    quietly replace length = length + m`k'^2 in 1
}
foreach k of numlist 1/384 {
    assert abs(p`k' - m`k' / sqrt(length)) < 1e-5 in 1
}
* more pieces than are computed at once, beside short documents
quietly replace text = 100 * (text + " ") in 1
tx embed, model(`"`model'"') generate(q) maxlength(6) truncation(split) cpu
assert r(N_split) == 1 & r(N) == 4
assert abs(q1 - w1) < 1e-5 in 2/4
tx embed in 1, model(`"`model'"') generate(long) truncation(split) cpu
assert r(N_split) == 1
restore
* the stop words follow language(): German words that carry nothing do not describe topics
preserve
clear
input str80 text int id
"Die Miete ist zu hoch und die Familien zahlen"       1
"Die Steuern sind zu hoch für die kleinen Firmen"     2
end
quietly expand 20
quietly replace id = _n
tx set text, id(id)
tx topics, model(`"`model'"') generate(g) k(2) language(german) frame(gw) minsize(2) replace
frame gw {
    quietly ds, has(type string)
    foreach v in `r(varlist)' {
        assert !inlist(`v', "die", "und", "ist", "zu")
        assert !strpos(" " + `v' + " ", " die ") & !strpos(" " + `v' + " ", " und ")
    }
}
restore

capture noisily tx topics, model(`"`model'"') generate(t6) maxlength(8) truncation(error)
assert _rc == 498
capture confirm variable t6
assert _rc == 111
capture noisily tx topics, emb(new) generate(t6) truncation(allow)
assert _rc == 198

display "PASS test_topics"
