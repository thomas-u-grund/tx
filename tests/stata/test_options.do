* Tokenising options: lengths, patterns, phrases, skip-grams, characters.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 1
generate key = "a"
generate text = "The United States of America and the united nations met in New York today."
tx set text, id(key)

program define words, rclass
    syntax [, *]
    tx token, name(t) replace `options'
    tx dtm, name(m) tokens(t) replace
    tx export, dtm(m) frame(cells) replace
    frame cells {
        sort term
        local all
        forvalues i = 1/`=_N' {
            local all `all' `=term[`i']'
        }
    }
    return local all `all'
end

words, minlength(4) maxlength(6)
assert "`r(all)'" == "states today united york"
words, keep(un* *ica)
assert "`r(all)'" == "america united"
words, drop(*e? "n?w") stopwords(english)
assert "`r(all)'" == "america nations today york"
tempname f
file open `f' using phrases.txt, write replace
file write `f' "united states of america" _n "new york" _n "united nations" _n
file close `f'
words, phrases(phrases.txt) stopwords(english) stem
assert "`r(all)'" == "met new_york today united_nations united_states_of_america"
words, ngrams(2) skip(0 1) keep(new york today)
assert "`r(all)'" == "new_today new_york york_today"
words, ngrams(2) skip(1)
assert strpos("`r(all)'", "united_of") & !strpos("`r(all)'", "united_states")
replace text = "Ab, cd-e 1!" in 1
words, characters(3)
assert "`r(all)'" == "abc bcd cde de1"
tx token, name(t) replace characters(3)
assert r(N_tokens) == 4
capture noisily tx stats, tokens(t) words
assert _rc == 198
capture noisily tx token, name(x) characters(3) stem
assert _rc == 198
capture noisily tx token, name(x) skip(1)
assert _rc == 198
capture noisily tx token, name(x) minlength(5) maxlength(3)
assert _rc == 198

display "PASS test_options"
